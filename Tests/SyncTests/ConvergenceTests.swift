import Foundation
import Testing
import WordModel
import WordStore

@MainActor
struct ConvergenceTests {
    private static let HEADWORDS = ["one", "two", "three", "four", "five"]
    private static let EDITS: [@MainActor (WordStore, inout SeededNumbers) throws -> Void] = [
        { store, numbers in
            let sentence = Bool.random(using: &numbers) ? "sentence \(numbers.next() % 100)" : ""
            try store.add(Word(language: "en", headword: HEADWORDS.randomElement(using: &numbers)!, sentence: sentence))
        },
        { store, numbers in
            guard var word = try store.words().randomElement(using: &numbers) else { return }
            word.meaning = "meaning \(numbers.next() % 100)"
            word.meaningSource = .user
            try store.update(word)
        },
        { store, numbers in
            guard var word = try store.words().randomElement(using: &numbers) else { return }
            word.headword = HEADWORDS.randomElement(using: &numbers)!
            do { try store.update(word) } catch WordStoreError.duplicate {}
        },
        { store, numbers in
            guard let word = try store.words().randomElement(using: &numbers) else { return }
            try store.setLearned(!word.isLearned, for: [word])
        },
        { store, numbers in
            guard let word = try store.words().randomElement(using: &numbers) else { return }
            try store.delete([word])
        },
    ]

    @Test(arguments: 1...40) func randomEditsEndWithTheSameWordsEverywhere(seed: UInt64) async throws {
        var numbers = SeededNumbers(state: seed)
        let server = try TestServer()
        let devices = try (0..<3).map { _ in try TestDevice(server) }
        for _ in 0..<60 {
            let device = devices.randomElement(using: &numbers)!
            switch numbers.next() % 12 {
            case 0...2: try await device.sync()
            case 3: device.restart()
            case 4: server.restart()
            case 5...6: try Self.EDITS.randomElement(using: &numbers)!(server.store, &numbers)
            default: try Self.EDITS.randomElement(using: &numbers)!(device.store, &numbers)
            }
            try await Task.sleep(for: .milliseconds(2))
        }
        for device in devices + devices + devices { try await device.sync() }
        let words = Set(try server.store.words())
        #expect(try devices.map { try Set($0.store.words()) } == [words, words, words])
        #expect(Set(words.map(\.headword)).count == words.count)
        for device in devices + devices { try await device.sync() }
        #expect(server.requests.suffix(3).flatMap(\.changes) == [])
    }

    @Test(arguments: 1...40) func lastChangeOfEveryKindStays(seed: UInt64) async throws {
        var numbers = SeededNumbers(state: seed)
        let server = try TestServer()
        let devices = try (0..<3).map { _ in try TestDevice(server) }
        var last = try server.store.add(Word(language: "en", headword: "go")).word
        for device in devices { try await device.sync() }
        for step in 0..<30 {
            let device = devices.randomElement(using: &numbers)!
            var word = try device.store.words()[0]
            switch numbers.next() % 6 {
            case 0:
                word.meaning = "meaning \(step)"
                last.meaning = word.meaning
                try device.store.update(word)
            case 1:
                word.needsReview.toggle()
                last.needsReview = word.needsReview
                try device.store.update(word, changesCard: false)
            case 2:
                last.isLearned = !word.isLearned
                try device.store.setLearned(last.isLearned, for: [word])
            default: try await device.sync()
            }
            try await Task.sleep(for: .milliseconds(2))
        }
        for device in devices + devices { try await device.sync() }
        for store in [server.store] + devices.map(\.store) {
            let word = try store.words()[0]
            #expect(word.meaning == last.meaning)
            #expect(word.needsReview == last.needsReview && word.isLearned == last.isLearned)
        }
    }
}

struct SeededNumbers: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = (state ^ (state >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}

import Foundation
import WordModel

public struct LanguageDetector: Sendable {
    private let userLanguages: [String]
    private let languagesOf: @Sendable (String) -> Set<String>

    public init(userLanguages: [String], languagesOf: @escaping @Sendable (String) -> Set<String>) {
        self.userLanguages = userLanguages
        self.languagesOf = languagesOf
    }

    public func detect(word: String, sentence: String) -> LanguageGuess {
        if let guess = byScript(word, sentence) { return guess }
        let known = languages(knowing: word)
        let others = Script.isUnspaced(word) ? known : known.subtracting([LANGUAGE_CODES.JAPANESE])
        let context = context(of: word, in: sentence)
        let best = scores(of: context, weight: { weight($0, others) }).first { $0.score >= MIN_SCORES.SENTENCE }?.code
        if !context.isEmpty, let guess = bySentence(word, context, best, others) { return guess }
        let guess = others.isEmpty && !known.isEmpty ? uncertain(LANGUAGE_CODES.JAPANESE) : byWord(word, others)
        return best == nil ? guess : uncertain(guess.code)
    }

    private func context(of word: String, in sentence: String) -> String {
        let context = Script.hasKanji(word) ? sentence : String(sentence.map { $0.isUnspaced ? " " : $0 })
        return context.count(where: \.isLetter) > word.count(where: \.isLetter) ? context : ""
    }

    private func languages(knowing word: String) -> Set<String> {
        languagesOf(word).union(languagesOf(word.lowercased())).intersection(userLanguages)
    }

    private func byScript(_ word: String, _ sentence: String) -> LanguageGuess? {
        if Script.hasKana(word) { return certain(LANGUAGE_CODES.JAPANESE) }
        if Script.hasHangul(word) { return certain(LANGUAGE_CODES.KOREAN) }
        if Script.hasKanji(word) {
            if Script.hasKana(sentence) { return certain(LANGUAGE_CODES.JAPANESE) }
            let learnsJapanese =
                userLanguages.contains(LANGUAGE_CODES.JAPANESE) && !userLanguages.contains(LANGUAGE_CODES.CHINESE)
            return learnsJapanese ? LanguageGuess(code: LANGUAGE_CODES.JAPANESE, isCertain: !isChinese(sentence)) : nil
        }
        return isAbbreviation(word) && isMostlyJapanese(sentence, without: word) ? certain(LANGUAGE_CODES.JAPANESE) : nil
    }

    private func isChinese(_ sentence: String) -> Bool {
        guard let best = scores(of: sentence, weight: { _ in 1 }).first else { return false }
        return best.code == LANGUAGE_CODES.CHINESE && best.score >= MIN_SCORES.CHINESE
    }

    private func isAbbreviation(_ word: String) -> Bool { word.contains(where: \.isLetter) && word == word.uppercased() }

    private func isMostlyJapanese(_ sentence: String, without word: String) -> Bool {
        let rest = sentence.replacing(word, with: "")
        let japanese = rest.count(where: \.isUnspaced)
        return Script.hasKana(rest) && japanese * 2 >= rest.count(where: \.isLetter)
    }

    private func bySentence(_ word: String, _ context: String, _ best: String?, _ known: Set<String>) -> LanguageGuess? {
        let onlyKnown = known.count == 1 ? known.first : nil
        if let best, best == onlyKnown { return certain(best) }

        let candidates = known.isEmpty ? Set(userLanguages) : known
        let unseenBySystem = candidates.subtracting(LanguageRecognizer.LANGUAGES)
        if let best, known.contains(best), unseenBySystem.isEmpty, isClearly(best, context) { return certain(best) }

        let isOnlyChoice = onlyKnown.map { best == nil || unseenBySystem.contains($0) } ?? false
        let counted = byKnownWords(word, context, candidates, isOnlyChoice)
        guard let best, userLanguages.contains(best) else { return counted }
        if let counted, unseenBySystem.contains(counted.code) { return counted }
        if isOnlyChoice, let onlyKnown { return uncertain(onlyKnown) }
        guard known.contains(best) else {
            return LanguageGuess(code: best, isCertain: known.isEmpty && unseenBySystem.isEmpty)
        }
        if let counted, counted.code != best, unseenBySystem.isEmpty { return uncertain(counted.code) }
        return LanguageGuess(code: best, isCertain: counted != nil)
    }

    private func isClearly(_ code: String, _ context: String) -> Bool {
        scores(of: context, weight: { _ in 1 }).contains { $0.code == code && $0.score >= MIN_SCORES.CLEAR_SENTENCE }
    }

    private func byKnownWords(_ word: String, _ sentence: String, _ candidates: Set<String>, _ isOnlyChoice: Bool)
        -> LanguageGuess?
    {
        if Script.hasKanji(word) {
            guard candidates.contains(LANGUAGE_CODES.CHINESE) else { return nil }
            return LanguageGuess(code: LANGUAGE_CODES.CHINESE, isCertain: isOnlyChoice)
        }
        let words = sentence.split { !$0.isLetter && !MARKS.APOSTROPHES.contains($0) }.map(String.init)
        let counts = words.reduce(into: [String: Int]()) { counts, word in
            for code in languages(knowing: word) { counts[code, default: 0] += 1 }
        }
        guard let best = counts.filter({ candidates.contains($0.key) }).max(by: { $0.value < $1.value }),
            counts.allSatisfy({ $0.key == best.key || $0.value < best.value })
        else { return nil }
        let isSentenceKnown = Double(best.value) >= MIN_SCORES.KNOWN_WORDS * Double(words.count)
        return LanguageGuess(code: best.key, isCertain: isOnlyChoice || isSentenceKnown)
    }

    private func byWord(_ word: String, _ known: Set<String>) -> LanguageGuess {
        let mine = userLanguages.filter(known.contains)
        if mine.count == 1 { return certain(mine[0]) }

        let candidates = mine.isEmpty ? languages(writtenLike: word) : mine
        let spelled = SystemSpelling.languages(accepting: word, among: candidates)
        if spelled.count == 1 { return LanguageGuess(code: spelled[0], isCertain: known.isEmpty) }

        let learned = mine.filter { $0 != LANGUAGE_CODES.POLISH }
        if learned.count == 1 { return uncertain(learned[0]) }
        let best = scores(of: word, weight: { weight($0, known) }).first { candidates.contains($0.code) }
        return uncertain(best?.code ?? candidates.first ?? LANGUAGE_CODES.ENGLISH)
    }

    private func languages(writtenLike word: String) -> [String] {
        let isUnspaced = Script.isUnspaced(word)
        let similar = userLanguages.filter { Self.UNSPACED_LANGUAGES.contains($0) == isUnspaced }
        guard similar.isEmpty else { return similar }
        return isUnspaced ? Self.UNSPACED_LANGUAGES : userLanguages
    }

    private func weight(_ code: String, _ known: Set<String>) -> Double {
        (userLanguages.contains(code) ? WEIGHTS.USER_LANGUAGE : 1) * (known.contains(code) ? WEIGHTS.KNOWN_WORD : 1)
    }

    private func scores(of text: String, weight: (String) -> Double) -> [(code: String, score: Double)] {
        let scores = LanguageRecognizer.probabilities(of: text)
            .filter { Languages.ALL.contains($0.key) }
            .map { (code: $0.key, score: $0.value * weight($0.key)) }
        let total = scores.map(\.score).reduce(0, +)
        return scores.map { ($0.code, $0.score / total) }.sorted { $0.score > $1.score }
    }

    private func certain(_ code: String) -> LanguageGuess { LanguageGuess(code: code, isCertain: true) }
    private func uncertain(_ code: String) -> LanguageGuess { LanguageGuess(code: code, isCertain: false) }
}

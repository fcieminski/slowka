import Foundation
import NaturalLanguage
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
        let known = languagesOf(word).union(languagesOf(word.lowercased())).intersection(Languages.ALL)
        let others = Script.isUnspaced(word) ? known : known.subtracting([LANGUAGE_CODES.JAPANESE])
        if let guess = bySentence(word, sentence, others) { return guess }
        let isOnlyJapanese = others.isEmpty && !known.isEmpty && userLanguages.contains(LANGUAGE_CODES.JAPANESE)
        return isOnlyJapanese ? uncertain(LANGUAGE_CODES.JAPANESE) : byWord(word, others)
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
        let rest = sentence.replacingOccurrences(of: word, with: "")
        let japanese = rest.count(where: \.isUnspaced)
        return Script.hasKana(rest) && japanese * 2 >= rest.count(where: \.isLetter)
    }

    private func bySentence(_ word: String, _ sentence: String, _ known: Set<String>) -> LanguageGuess? {
        let context = Script.hasKanji(word) ? sentence : String(sentence.map { $0.isUnspaced ? " " : $0 })
        guard context.count(where: \.isLetter) > word.count(where: \.isLetter) else { return nil }
        guard let best = scores(of: context, weight: { weight($0, known) }).first, best.score >= MIN_SCORES.SENTENCE else {
            return nil
        }
        let isContradicted =
            userLanguages.contains(best.code) && !known.contains(best.code) && !known.isDisjoint(with: userLanguages)
        return LanguageGuess(code: best.code, isCertain: !isContradicted)
    }

    private func byWord(_ word: String, _ known: Set<String>) -> LanguageGuess {
        let mine = userLanguages.filter(known.contains)
        if mine.count == 1 { return LanguageGuess(code: mine[0], isCertain: !looksForeign(word, known)) }

        let candidates = mine.isEmpty ? userLanguages : mine
        if known.isEmpty || mine.count > 1 {
            let spelled = SystemSpelling.languages(accepting: word, among: candidates)
            if spelled.count == 1 { return LanguageGuess(code: spelled[0], isCertain: known.isEmpty) }
        }
        let learned = mine.filter { $0 != LANGUAGE_CODES.POLISH }
        if learned.count == 1 { return uncertain(learned[0]) }
        let possible = mine.isEmpty ? known : Set(mine)
        let scores = scores(of: word, weight: { weight($0, known) })
        let best = scores.first { possible.contains($0.code) } ?? scores.first
        return uncertain(best?.code ?? candidates.first ?? Languages.ALL[0])
    }

    private func looksForeign(_ word: String, _ known: Set<String>) -> Bool {
        guard let best = scores(of: word, weight: { _ in 1 }).first else { return false }
        return best.score >= MIN_SCORES.FOREIGN_WORD && !userLanguages.contains(best.code) && known.contains(best.code)
    }

    private func weight(_ code: String, _ known: Set<String>) -> Double {
        (userLanguages.contains(code) ? WEIGHTS.USER_LANGUAGE : 1) * (known.contains(code) ? WEIGHTS.KNOWN_WORD : 1)
    }

    private func scores(of text: String, weight: (String) -> Double) -> [(code: String, score: Double)] {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text.precomposedStringWithCanonicalMapping.replacingOccurrences(of: Self.STRESS_MARK, with: ""))
        let hypotheses = recognizer.languageHypotheses(withMaximum: Languages.ALL.count)
        let scores = Dictionary(
            hypotheses.map { (String($0.key.rawValue.prefix(Self.LANGUAGE_CODE_LENGTH)), $0.value) }, uniquingKeysWith: +
        )
        .filter { Languages.ALL.contains($0.key) }
        .map { (code: $0.key, score: $0.value * weight($0.key)) }
        let total = scores.map(\.score).reduce(0, +)
        return scores.map { ($0.code, $0.score / total) }.sorted { $0.score > $1.score }
    }

    private func certain(_ code: String) -> LanguageGuess { LanguageGuess(code: code, isCertain: true) }
    private func uncertain(_ code: String) -> LanguageGuess { LanguageGuess(code: code, isCertain: false) }
}

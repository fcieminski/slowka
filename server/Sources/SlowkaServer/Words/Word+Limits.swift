import Hummingbird
import Sync
import WordModel
import WordStore

extension String {
    func isLonger(than limit: Int) -> Bool {
        unicodeScalars.count > limit * WORD_LIMITS.CODE_POINTS_PER_CHARACTER || count > limit
    }

    var cleaned: String {
        var marks = 0
        let kept = unicodeScalars.filter { scalar in
            marks = scalar.properties.canonicalCombiningClass == .notReordered ? 0 : marks + 1
            return marks <= WORD_LIMITS.MARKS_ON_LETTER && scalar != "\0"
        }
        return String(kept)
    }
}

extension Word {
    var cleaned: Word {
        WORD_LIMITS.TEXTS.reduce(into: self) { $0[keyPath: $1] = $0[keyPath: $1].cleaned }
    }

    var isTooLongToAnalyze: Bool {
        [headword, reading, surface].contains { $0.isLonger(than: WORD_LIMITS.SHORT_TEXT) }
    }

    func checked(was old: Word? = nil) throws -> Word {
        let isShortEnough = WORD_LIMITS.FIELDS.allSatisfy { field, limit in
            self[keyPath: field] == old?[keyPath: field] || !self[keyPath: field].isLonger(than: limit)
        }
        let requirements = [
            (headword.contains { !$0.isWhitespace }, MESSAGES.EMPTY_WORD),
            (Languages.ALL.contains(language), MESSAGES.UNKNOWN_LANGUAGE),
            (isShortEnough, MESSAGES.TOO_LONG),
        ]
        for (isMet, message) in requirements where !isMet { throw HTTPError(.unprocessableContent, message: message) }
        return self
    }
}

extension SyncRequest {
    var repeatsWord: Bool { Set(changes.map(\.word.id)).count < changes.count }

    var cleaned: SyncRequest {
        let changes = changes.map {
            WordChange(
                word: $0.word.cleaned, textAt: $0.textAt, learnedAt: $0.learnedAt, reviewAt: $0.reviewAt,
                isDeleted: $0.isDeleted)
        }
        return SyncRequest(serverRun: serverRun, after: after, changes: changes)
    }
}

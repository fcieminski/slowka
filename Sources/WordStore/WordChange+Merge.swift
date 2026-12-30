import Foundation
import WordModel

extension WordChange {
    func merged(with mine: WordChange) -> WordChange? {
        if isDeleted || mine.isDeleted { return rank > mine.rank ? self : nil }
        let text = textRank > mine.textRank ? self : mine
        let learned = learnedRank > mine.learnedRank ? self : mine
        let review = reviewRank > mine.reviewRank ? self : mine
        var word = text.word
        word.isLearned = learned.word.isLearned
        word.needsReview = review.word.needsReview
        let merged = WordChange(
            word: word, textAt: text.textAt, learnedAt: learned.learnedAt, reviewAt: review.reviewAt, isDeleted: false)
        return merged == mine ? nil : merged
    }

    private var rank: (Date, Int) { (changedAt, isDeleted ? 0 : 1) }

    private var learnedRank: (Date, Int) { (learnedAt, word.isLearned ? 1 : 0) }

    private var reviewRank: (Date, Int) { (reviewAt, word.needsReview ? 1 : 0) }

    private var textRank: (Date, Date, String) {
        (textAt, word.modifiedAt, Word.TEXT_FIELDS.map { $0.text(word) }.joined(separator: "\n"))
    }

    func joined(with other: WordChange) -> WordChange {
        let isOlder = (word.createdAt, word.id.uuidString) < (other.word.createdAt, other.word.id.uuidString)
        var kept = isOlder ? word : other.word
        let dropped = isOlder ? other.word : word
        kept.takeMissingSentence(from: dropped)
        if dropped.meaningSource == .user, kept.meaningSource != .user {
            kept.meaning = dropped.meaning
            kept.meaningSource = .user
        }
        kept.modifiedAt = max(changedAt, other.changedAt).addingTimeInterval(CHANGE_TIME.STEP_IN_SECONDS)
        return WordChange(word: kept, changedAt: kept.modifiedAt, isDeleted: false)
    }
}

extension Word {
    @discardableResult
    mutating func takeMissingSentence(from other: Word) -> Bool {
        guard sentence.isEmpty, !other.sentence.isEmpty else { return false }
        sentence = other.sentence
        surface = other.surface
        origin = other.origin
        return true
    }
}

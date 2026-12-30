extension Word {
    public mutating func undoEdit(from old: Word, to new: Word) {
        for field in Self.TEXT_FIELDS where field.text(old) != field.text(new) { field.copy(old, &self) }
        if old.needsReview != new.needsReview { needsReview = old.needsReview }
    }
}

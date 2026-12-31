enum LEXICON_QUERIES {
    static let VERSION = "PRAGMA user_version"
    static let CHECK = "PRAGMA quick_check(1)"
    static let CHECK_PASSED = "ok"

    static let SOURCES = "SELECT name, license, license_url, url, downloaded FROM source ORDER BY id"

    static let ENTRIES = """
        SELECT entry.id, coalesce(form.headword, entry.headword), coalesce(form.reading, entry.reading),
               part_of_speech.label, entry.senses, form.inflected, form.rank
        FROM form
        JOIN entry ON entry.id = form.entry
        JOIN part_of_speech ON part_of_speech.id = entry.part_of_speech
        WHERE form.text = ?
        ORDER BY form.rank, form.entry
        """

    static let HEADWORDS = """
        SELECT DISTINCT coalesce(form.headword, entry.headword)
        FROM form
        JOIN entry ON entry.id = form.entry
        WHERE form.text = ?
        """

    static let JAPANESE_HEADWORDS = """
        SELECT entry.id, entry.headword, part_of_speech.jmdict, entry.priority
        FROM form
        JOIN entry ON entry.id = form.entry
        JOIN part_of_speech ON part_of_speech.id = entry.part_of_speech
        WHERE form.text = ?
        """

    static let NEEDING_TABLES = [SOURCES, ENTRIES, HEADWORDS, JAPANESE_HEADWORDS]
}

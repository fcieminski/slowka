enum LEXICON_QUERIES {
    static let VERSION = "PRAGMA user_version"

    static let SOURCES = "SELECT name, license, license_url, url, downloaded FROM source ORDER BY id"

    static let ENTRIES = """
        SELECT entry.id, coalesce(form.headword, entry.headword), coalesce(form.reading, entry.reading),
               part_of_speech.label, entry.senses, form.inflected, form.rank
        FROM form
        JOIN entry ON entry.id = form.entry
        JOIN part_of_speech ON part_of_speech.id = entry.part_of_speech
        WHERE form.text = ? AND form.language = ?
        ORDER BY form.rank, form.entry
        """

    static let LANGUAGES = """
        SELECT DISTINCT form.language, coalesce(form.headword, entry.headword)
        FROM form
        JOIN entry ON entry.id = form.entry
        WHERE form.text = ?
        """

    static let JAPANESE_HEADWORDS = """
        SELECT entry.id, entry.headword, part_of_speech.jmdict, entry.priority
        FROM form
        JOIN entry ON entry.id = form.entry
        JOIN part_of_speech ON part_of_speech.id = entry.part_of_speech
        WHERE form.text = ? AND form.language = ?
        """

    static let NEEDING_TABLES = [SOURCES, ENTRIES, LANGUAGES, JAPANESE_HEADWORDS]
}

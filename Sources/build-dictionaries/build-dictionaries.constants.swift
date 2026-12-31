enum DEFAULTS {
    static let SOURCES = "source-data"
    static let RESOURCES = "Resources"
}

enum TEXTS {
    static let ALREADY_BUILT = "The dictionaries are already built. Delete them to build them again."
    static let MISSING_FILES = "Download the files with tools/get_sources.sh, these are missing:\n"
    static let DAMAGED = "One of the downloaded files is damaged. Download them again with tools/get_sources.sh."
    static let PART_OF_MAZUREK = "Some of the 32 files of the Japanese dictionary by Fryderyk Mazurek are missing, see README.md."
    static let WITHOUT_MAZUREK = """
        WARNING: there are no files of the Japanese dictionary by Fryderyk Mazurek.
        The Japanese dictionary will come from the Polish Wiktionary only and will know far fewer words.
        """
}

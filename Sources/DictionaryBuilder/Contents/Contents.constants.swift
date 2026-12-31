import WordModel

extension DictionaryContents {
    static let LOWEST_PRIORITY = 255
    static let LANGUAGE_RANKED_BY_POSITION = LANGUAGE_CODES.JAPANESE
    static let DATE_FORMAT = "yyyy-MM-dd"
}

extension Source {
    static let DETAILS: [Source: SourceDetails] = [
        .mazurek: SourceDetails(
            name: "Słownik japońsko-polski",
            license: "Fryderyk Mazurek, CC BY-NC-SA 4.0, na podstawie JMdict/EDRDG",
            licenseURL: "https://creativecommons.org/licenses/by-nc-sa/4.0/deed.pl",
            url: "https://archive.softwareheritage.org/swh:1:rev:21f3d17e608350f325ceee1c2b30023931cbabb5"),
        .wiktionary: SourceDetails(
            name: "Polski Wikisłownik",
            license: "CC BY-SA 4.0, wyciąg z kaikki.org",
            licenseURL: "https://creativecommons.org/licenses/by-sa/4.0/deed.pl",
            url: "https://pl.wiktionary.org"),
        .uniMorph: SourceDetails(
            name: "Odmiana słów UniMorph",
            license: "CC BY-SA 3.0",
            licenseURL: "https://creativecommons.org/licenses/by-sa/3.0/deed.pl",
            url: "https://unimorph.github.io"),
        .wikDict: SourceDetails(
            name: "WikDict",
            license: "CC BY-SA 4.0, na podstawie Wikisłowników",
            licenseURL: "https://creativecommons.org/licenses/by-sa/4.0/deed.pl",
            url: "https://www.wikdict.com"),
    ]
}

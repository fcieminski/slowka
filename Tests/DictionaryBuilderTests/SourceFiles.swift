import Foundation
import TestSupport
import WordModel
import zlib

@testable import DictionaryBuilder

struct SourceFiles {
    static let FILLERS = fillers(language: "es")
    private let folder = TemporaryFolder()

    static func word(
        _ headword: String, partOfSpeech: String = "rzeczownik", language: String = "es", tags: [String] = [],
        glosses: [String], forms: [(text: String, tags: [String])] = [], translations: [(language: String, word: String)] = []
    ) -> String {
        let item: [String: Any] = [
            "word": headword, "lang_code": language, "lang": "język \(language)", "pos_title": partOfSpeech, "tags": tags,
            "senses": [["glosses": glosses]], "forms": forms.map { ["form": $0.text, "tags": $0.tags] },
            "translations": translations.map { ["lang_code": $0.language, "word": $0.word] },
        ]
        return String(decoding: try! JSONSerialization.data(withJSONObject: item), as: UTF8.self)
    }

    static func fillers(language: String) -> [String] {
        (0..<DictionaryBuilder.MIN_WORDS).map { word("relleno\($0)", language: language, glosses: ["wypełnienie \($0)"]) }
    }

    static func redirect(from title: String, to target: String) -> String {
        #"{"title": "\#(title)", "redirect": "\#(target)"}"#
    }

    func path(_ name: String) -> URL { folder.url.appending(path: name) }

    func file(_ name: String, _ lines: [String]) throws -> URL {
        let file = path(name)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(lines.joined(separator: "\n").utf8).write(to: file)
        return file
    }

    func compressedFile(_ name: String, _ lines: [String]) throws -> URL {
        let file = path(name)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let compressed = gzopen(file.path, "wb")
        let data = Data(lines.joined(separator: "\n").utf8)
        _ = data.withUnsafeBytes { gzwrite(compressed, $0.baseAddress, UInt32($0.count)) }
        gzclose(compressed)
        return file
    }

    func catalog(_ popularities: [WordKey: Int] = [:], redirects: [Redirect] = []) throws -> DictionaryCatalog {
        let file = path("catalog-\(UUID().uuidString).sqlite")
        let language = DictionaryLanguage(code: "es", nameInWiktionary: "język hiszpański", wordCount: 1)
        try DictionaryCatalog.write(
            [BuiltDictionary(language: language, popularities: popularities)], redirects: redirects, to: file)
        return try DictionaryCatalog(file)
    }

    func wikDict(
        _ rows: [(headword: String, identifier: String, translations: String, isGood: Bool)], in folder: String = "wikdict"
    ) throws -> URL {
        let file = path(folder + "/es-pl.sqlite3")
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let database = try Database(path: file.path)
        try database.execute("CREATE TABLE translation (written_rep, lexentry, sense_num, trans_list, is_good)")
        for row in rows {
            try database.run(
                "INSERT INTO translation VALUES (?, ?, 1, ?, ?)",
                [.text(row.headword), .text(row.identifier), .text(row.translations), .integer(row.isGood ? 1 : 0)])
        }
        return file
    }
}

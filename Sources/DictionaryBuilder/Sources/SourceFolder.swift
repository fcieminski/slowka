import Foundation

public struct SourceFolder: Sendable {
    let mazurek: [URL]
    let wiktionary: URL
    private let uniMorph: [String: URL]
    private let wikDict: [String: URL]

    public init(_ folder: URL) {
        mazurek = Self.mazurekFiles(in: folder.appending(path: "mazurek").resolvingSymlinksInPath())
        wiktionary = folder.appending(path: "wiktionary/raw-wiktextract-data.jsonl.gz")
        uniMorph = UniMorph.FILES.mapValues { folder.appending(path: "unimorph/\($0)") }
        wikDict = Dictionary(
            uniqueKeysWithValues: WikDict.LANGUAGES.map { ($0, folder.appending(path: "wikdict/\($0)-pl.sqlite3")) })
    }

    public var hasMazurek: Bool { !mazurek.isEmpty }
    public var hasPartOfMazurek: Bool { hasMazurek && mazurek.count != Self.MAZUREK_FILE_COUNT }

    public var missingFiles: [String] {
        ([wiktionary] + uniMorph.values + wikDict.values).map(\.path)
            .filter { !FileManager.default.fileExists(atPath: $0) }.sorted()
    }

    func files(of language: String) -> DictionarySources {
        DictionarySources(wiktionary: wiktionary, uniMorph: uniMorph[language], wikDict: wikDict[language])
    }

    private static func mazurekFiles(in folder: URL) -> [URL] {
        let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        return (files ?? []).filter { $0.lastPathComponent.hasPrefix(MAZUREK_PREFIX) }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
}

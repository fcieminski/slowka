import AnkiExport
import Foundation
import WordModel

struct AppSettings: Codable, Equatable {
    var userLanguages = Languages.USUAL
    var captureHotKey = HOT_KEYS.CAPTURE
    var snipHotKey = HOT_KEYS.SNIP
    var voices: [String: String] = [:]
    var anki = AnkiOptions()

    static func load(from folder: URL) -> AppSettings? {
        let file = folder.appending(path: FILES.SETTINGS)
        let damaged = folder.appending(path: FILES.DAMAGED_SETTINGS)
        guard let data = try? Data(contentsOf: file) else { return AppSettings() }
        if let settings = try? JSONDecoder().decode(AppSettings.self, from: data) { return settings }
        try? FileManager.default.removeItem(at: damaged)
        try? FileManager.default.moveItem(at: file, to: damaged)
        return nil
    }

    func save(to folder: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(self).write(to: folder.appending(path: FILES.SETTINGS), options: .atomic)
    }
}

extension AppSettings {
    init(from decoder: Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        let standard = AppSettings()
        userLanguages = try saved.decodeIfPresent([String].self, forKey: .userLanguages) ?? standard.userLanguages
        captureHotKey = try saved.decodeIfPresent(KeyCombination.self, forKey: .captureHotKey) ?? standard.captureHotKey
        snipHotKey = try saved.decodeIfPresent(KeyCombination.self, forKey: .snipHotKey) ?? standard.snipHotKey
        voices = try saved.decodeIfPresent([String: String].self, forKey: .voices) ?? standard.voices
        anki = try saved.decodeIfPresent(AnkiOptions.self, forKey: .anki) ?? standard.anki
    }
}

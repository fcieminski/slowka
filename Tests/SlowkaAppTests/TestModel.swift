import Foundation
import TestSupport
import WordModel

@testable import SlowkaApp

extension AppModel {
    static func forTests(in folder: TemporaryFolder, words: [Word] = []) throws -> AppModel {
        let model = try AppModel(folder: folder.url, resources: resources(in: folder))
        model.undoManager.groupsByEvent = false
        for word in words { model.step { $0.add(word) } }
        return model
    }

    static func resources(in folder: TemporaryFolder) throws -> URL {
        let resources = folder.url.appending(path: "resources")
        if !FileManager.default.fileExists(atPath: resources.path) { try TestDictionaries.linkUsual(into: resources) }
        return resources
    }

    func step(_ action: (AppModel) -> Void) {
        undoManager.beginUndoGrouping()
        action(self)
        undoManager.endUndoGrouping()
    }
}

final class FailureLog {
    private(set) var messages: [String] = []

    init(of model: AppModel) {
        model.showNotice = { if case .failure(let message) = $0 { self.messages.append(message) } }
    }
}

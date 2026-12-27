import Foundation
import WordModel

struct WindowActions {
    let openImage: () -> Void
    let openFiles: ([URL]) -> Void
}

struct ExportRequest: Identifiable {
    let id = UUID()
    let words: [Word]
}

extension ExportView {
    enum Stage {
        case options
        case working(done: Int)
        case finished(AnkiExporter.Outcome, file: URL)
        case failed(String)
    }
}

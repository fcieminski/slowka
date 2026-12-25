import Foundation

struct WindowActions {
    let openImage: () -> Void
    let openFiles: ([URL]) -> Void
}

extension ExportView {
    enum Stage {
        case options
        case working(done: Int)
        case finished(AnkiExporter.Outcome, file: URL)
        case failed(String)
    }
}

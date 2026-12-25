import AppKit

final class ServiceProvider: NSObject {
    private let receiveText: (String) -> Void
    private let receiveFiles: ([URL]) -> Void

    init(receiveText: @escaping (String) -> Void, receiveFiles: @escaping ([URL]) -> Void) {
        self.receiveText = receiveText
        self.receiveFiles = receiveFiles
    }

    @objc func addSelection(_ pasteboard: NSPasteboard, userData: String, error: AutoreleasingUnsafeMutablePointer<NSString>) {
        receiveText(pasteboard.text)
    }

    @objc func readImages(_ pasteboard: NSPasteboard, userData: String, error: AutoreleasingUnsafeMutablePointer<NSString>) {
        receiveFiles(pasteboard.readObjects(forClasses: [NSURL.self]) as? [URL] ?? [])
    }
}

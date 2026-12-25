import AppKit

extension NSPasteboard {
    var text: String {
        if let plain = string(forType: .string) { return plain }
        let styled = readObjects(forClasses: [NSAttributedString.self]) as? [NSAttributedString]
        return styled?.first?.string ?? ""
    }
}

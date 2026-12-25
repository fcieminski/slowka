import AppKit
import ApplicationServices
import Capture

enum SelectionReader {
    private typealias Surroundings = (text: String, offset: Int)

    static var isAllowed: Bool { AXIsProcessTrusted() }

    static func requestPermission() { AXIsProcessTrustedWithOptions([ATTRIBUTES.ASK_FOR_PERMISSION: true] as CFDictionary) }

    static func read(from app: NSRunningApplication) async -> Selection? {
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), LIMITS.ANSWER_TIMEOUT_SECONDS)
        let application = AXUIElementCreateApplication(app.processIdentifier)
        for _ in 0..<LIMITS.ATTEMPTS {
            if let element: AXUIElement = application.value(kAXFocusedUIElementAttribute),
                let text: String = element.value(kAXSelectedTextAttribute), !text.isEmpty
            {
                let around = fieldText(element) ?? pageText(element) ?? ("", 0)
                return Selection(text: text, context: around.text, offset: around.offset, origin: app.localizedName ?? "")
            }
            AXUIElementSetAttributeValue(application, ATTRIBUTES.ELECTRON_ACCESS as CFString, kCFBooleanTrue)
            try? await Task.sleep(for: LIMITS.PAUSE_BETWEEN_ATTEMPTS)
        }
        return nil
    }

    private static func fieldText(_ element: AXUIElement) -> Surroundings? {
        guard let selected: AXValue = element.value(kAXSelectedTextRangeAttribute),
            let length: Int = element.value(kAXNumberOfCharactersAttribute)
        else { return nil }
        var range = CFRange()
        AXValueGetValue(selected, .cfRange, &range)
        let start = max(0, range.location - LIMITS.CONTEXT_LENGTH)
        let end = min(length, range.location + range.length + LIMITS.CONTEXT_LENGTH)
        var wide = CFRange(location: start, length: end - start)
        guard wide.length > 0, let parameter = AXValueCreate(.cfRange, &wide) else { return nil }
        let text: String? = element.value(kAXStringForRangeParameterizedAttribute, parameter: parameter)
        return text.map { ($0, range.location - start) }
    }

    private static func pageText(_ element: AXUIElement) -> Surroundings? {
        guard let selected: AXTextMarkerRange = element.value(ATTRIBUTES.MARKER_RANGE),
            let paragraph: AXTextMarkerRange = element.value(
                ATTRIBUTES.PARAGRAPH, parameter: AXTextMarkerRangeCopyStartMarker(selected)),
            let text: String = element.value(ATTRIBUTES.MARKER_STRING, parameter: paragraph)
        else { return nil }
        let before = AXTextMarkerRangeCreate(
            nil, AXTextMarkerRangeCopyStartMarker(paragraph), AXTextMarkerRangeCopyStartMarker(selected))
        let beginning: String? = element.value(ATTRIBUTES.MARKER_STRING, parameter: before)
        return (text, beginning?.utf16.count ?? 0)
    }
}

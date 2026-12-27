import AppKit
import Carbon.HIToolbox
import WordModel

enum HOT_KEYS {
    static let SERVICES_MENU = KeyCombination(keyCode: UInt32(kVK_F8), modifiers: UInt32(cmdKey), label: "⌘F8")
    static let CAPTURE = SERVICES_MENU
    static let SNIP = KeyCombination(keyCode: UInt32(kVK_F8), modifiers: UInt32(cmdKey | shiftKey), label: "⇧⌘F8")
    static let CHOICES: [KeyCombination] = [
        CAPTURE,
        SNIP,
        KeyCombination(keyCode: UInt32(kVK_F6), modifiers: UInt32(cmdKey), label: "⌘F6"),
        KeyCombination(keyCode: UInt32(kVK_F7), modifiers: UInt32(cmdKey), label: "⌘F7"),
        KeyCombination(keyCode: UInt32(kVK_F9), modifiers: UInt32(cmdKey), label: "⌘F9"),
        KeyCombination(keyCode: UInt32(kVK_ANSI_W), modifiers: UInt32(controlKey | optionKey | cmdKey), label: "⌃⌥⌘W"),
        KeyCombination(keyCode: UInt32(kVK_ANSI_E), modifiers: UInt32(controlKey | optionKey | cmdKey), label: "⌃⌥⌘E"),
    ]
}

enum SYSTEM_SETTINGS {
    static let VOICES = URL(string: "x-apple.systempreferences:com.apple.Accessibility-Settings.extension?TextToSpeech")!
}

extension HotKey {
    static let SIGNATURE: OSType = 0x534C_4F57
}

extension FrontApp {
    static let SERVICE_ACTIVATION_WINDOW_SECONDS: TimeInterval = 1
}

extension MachineTranslator {
    static let TARGET = Locale.Language(identifier: LANGUAGE_CODES.POLISH)
}

extension ScreenSnip {
    enum TOOL {
        static let PATH = "/usr/sbin/screencapture"
        static let SELECT_AREA = "-i"
        static let WITHOUT_SOUND = "-x"
    }
}

extension SelectionReader {
    enum ATTRIBUTES {
        static let MARKER_RANGE = "AXSelectedTextMarkerRange"
        static let PARAGRAPH = "AXParagraphTextMarkerRangeForTextMarker"
        static let MARKER_STRING = "AXStringForTextMarkerRange"
        static let ELECTRON_ACCESS = "AXManualAccessibility"
        static let ASK_FOR_PERMISSION = "AXTrustedCheckOptionPrompt"
    }

    enum LIMITS {
        static let CONTEXT_LENGTH = 400
        static let ATTEMPTS = 5
        static let PAUSE_BETWEEN_ATTEMPTS = Duration.milliseconds(120)
        static let ANSWER_TIMEOUT_SECONDS: Float = 1
    }
}

extension ClipboardCopy {
    enum LIMITS {
        static let CHECKS = 25
        static let PAUSE_BETWEEN_CHECKS = Duration.milliseconds(20)
    }

    enum COPY_SHORTCUT {
        static let KEY = "C"
        static let ONLY_COMMAND = 0
    }
}

extension AXUIElement {
    static let CORE_TYPES: [ObjectIdentifier: CFTypeID] = [
        ObjectIdentifier(AXUIElement.self): AXUIElementGetTypeID(),
        ObjectIdentifier(AXValue.self): AXValueGetTypeID(),
        ObjectIdentifier(AXTextMarkerRange.self): AXTextMarkerRangeGetTypeID(),
    ]
}

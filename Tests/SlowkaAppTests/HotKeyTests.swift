import AppKit
import Carbon.HIToolbox
import Testing

@testable import SlowkaApp

struct HotKeyTests {
    private static let INFO_PLIST = URL(filePath: #filePath).deletingLastPathComponent().appending(
        path: "../../Resources/Info.plist")

    @Test func defaultCaptureKeyIsTheKeyOfTheServicesMenu() throws {
        let info = try #require(NSDictionary(contentsOf: Self.INFO_PLIST))
        let services = try #require(info["NSServices"] as? [[String: Any]])
        let service = try #require(services.first { $0["NSMessage"] as? String == "addSelection" })
        let shortcut = try #require(service["NSKeyEquivalent"] as? [String: String])
        let commandF8 = "@" + String(try #require(UnicodeScalar(NSF8FunctionKey)))
        #expect(shortcut["default"] == commandF8)
        #expect(HOT_KEYS.SERVICES_MENU.keyCode == UInt32(kVK_F8))
        #expect(HOT_KEYS.SERVICES_MENU.modifiers == UInt32(cmdKey))
        #expect(HOT_KEYS.CAPTURE == HOT_KEYS.SERVICES_MENU)
    }
}

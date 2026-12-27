import SwiftUI
import Testing

@testable import SlowkaApp

struct FloatingPanelTests {
    private var content: some View { Color.clear.frame(width: 20, height: 20) }

    @Test(.timeLimit(.minutes(1))) func noticeStaysUnderPointerAndHidesAfterItLeaves() async throws {
        var pointer = CGPoint(x: 400, y: 400)
        let floating = FloatingPanel { pointer }
        floating.show(content, lifetime: .milliseconds(200))
        let panel = try #require(floating.panel)
        pointer = CGPoint(x: panel.frame.midX, y: panel.frame.midY)
        try await Task.sleep(for: .milliseconds(1500))
        #expect(panel.isVisible)
        pointer = CGPoint(x: panel.frame.maxX + 50, y: panel.frame.midY)
        try await waitUntilHidden(panel)
        #expect(floating.panel == nil)
    }

    @Test(.timeLimit(.minutes(1))) func noticeHidesAloneWhenNobodyPointsAtIt() async throws {
        let floating = FloatingPanel { CGPoint(x: 400, y: 400) }
        floating.show(content, lifetime: .milliseconds(50))
        try await waitUntilHidden(try #require(floating.panel))
    }

    private func waitUntilHidden(_ panel: NSPanel) async throws {
        while panel.isVisible { try await Task.sleep(for: .milliseconds(20)) }
    }
}

import AppKit
import Carbon.HIToolbox

final class HotKey {
    private static var actions: [UInt32: () -> Void] = [:]
    private static var handler: EventHandlerRef?

    private let id: UInt32
    private var reference: EventHotKeyRef?

    init(_ combination: KeyCombination, action: @escaping () -> Void) {
        id = (Self.actions.keys.max() ?? 0) + 1
        Self.installHandler()
        RegisterEventHotKey(
            combination.keyCode,
            combination.modifiers,
            EventHotKeyID(signature: Self.SIGNATURE, id: id),
            GetApplicationEventTarget(),
            0,
            &reference)
        Self.actions[id] = action
    }

    isolated deinit {
        UnregisterEventHotKey(reference)
        Self.actions[id] = nil
    }

    private static func installHandler() {
        guard handler == nil else { return }
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, _ in
                var pressed = EventHotKeyID()
                GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &pressed)
                let id = pressed.id
                MainActor.assumeIsolated { HotKey.actions[id]?() }
                return noErr
            },
            1,
            &type,
            nil,
            &handler)
    }
}

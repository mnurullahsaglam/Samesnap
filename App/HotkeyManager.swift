import AppKit
import Carbon.HIToolbox

/// Global hotkeys through Carbon `RegisterEventHotKey`. Works in the sandbox and
/// needs no Accessibility permission.
@MainActor
final class HotkeyManager {
    enum Action: UInt32 { case capture = 1, repeatCapture = 2 }

    enum KeyCode {
        static let four = UInt32(kVK_ANSI_4)
        static let r = UInt32(kVK_ANSI_R)
    }

    private var refs: [Action: EventHotKeyRef] = [:]
    private var handlers: [Action: () -> Void] = [:]
    private var eventHandler: EventHandlerRef?

    init() { installHandler() }

    func register(_ action: Action, keyCode: UInt32, modifiers: NSEvent.ModifierFlags, handler: @escaping () -> Void) {
        unregister(action)
        handlers[action] = handler
        var ref: EventHotKeyRef?
        let id = EventHotKeyID(signature: OSType(0x534E_4150) /* SNAP */, id: action.rawValue)
        let status = RegisterEventHotKey(keyCode, carbonFlags(modifiers), id, GetEventDispatcherTarget(), 0, &ref)
        if status == noErr, let ref { refs[action] = ref }
        // A failed register means another app owns the combo (for example the
        // system Cmd+Shift+4). Settings will surface this.
    }

    func unregister(_ action: Action) {
        if let ref = refs.removeValue(forKey: action) { UnregisterEventHotKey(ref) }
        handlers[action] = nil
    }

    private func fire(_ id: UInt32) {
        guard let action = Action(rawValue: id) else { return }
        handlers[action]?()
    }

    private func installHandler() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let me = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetEventDispatcherTarget(), { _, event, userData in
            var hotKeyID = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
            guard let userData else { return noErr }
            let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
            let id = hotKeyID.id
            MainActor.assumeIsolated { manager.fire(id) }
            return noErr
        }, 1, &spec, me, &eventHandler)
    }

    private func carbonFlags(_ flags: NSEvent.ModifierFlags) -> UInt32 {
        var result: UInt32 = 0
        if flags.contains(.command) { result |= UInt32(cmdKey) }
        if flags.contains(.shift) { result |= UInt32(shiftKey) }
        if flags.contains(.option) { result |= UInt32(optionKey) }
        if flags.contains(.control) { result |= UInt32(controlKey) }
        return result
    }
}

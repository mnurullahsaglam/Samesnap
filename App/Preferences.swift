import AppKit
import Carbon.HIToolbox
import Observation

/// A key + modifiers combo for a global hotkey.
struct Hotkey: Codable, Equatable {
    var keyCode: UInt32
    var modifiers: UInt // NSEvent.ModifierFlags raw value, device-independent bits only

    var flags: NSEvent.ModifierFlags { NSEvent.ModifierFlags(rawValue: modifiers) }

    init(keyCode: UInt32, flags: NSEvent.ModifierFlags) {
        self.keyCode = keyCode
        self.modifiers = flags.intersection([.command, .shift, .option, .control]).rawValue
    }

    static let defaultCapture = Hotkey(keyCode: UInt32(kVK_ANSI_4), flags: [.control, .shift])
    static let defaultRepeat = Hotkey(keyCode: UInt32(kVK_ANSI_R), flags: [.control, .shift])
    static let systemArea = Hotkey(keyCode: UInt32(kVK_ANSI_4), flags: [.command, .shift])

    var display: String {
        var s = ""
        if flags.contains(.control) { s += "⌃" }
        if flags.contains(.option) { s += "⌥" }
        if flags.contains(.shift) { s += "⇧" }
        if flags.contains(.command) { s += "⌘" }
        return s + Hotkey.keyName(keyCode)
    }

    static func keyName(_ code: UInt32) -> String {
        let special: [Int: String] = [
            kVK_Return: "↩", kVK_Space: "Space", kVK_Tab: "⇥", kVK_Delete: "⌫", kVK_Escape: "⎋",
            kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
            kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6",
            kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
        ]
        if let name = special[Int(code)] { return name }
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let ptr = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
        else { return "?" }
        let data = Unmanaged<CFData>.fromOpaque(ptr).takeUnretainedValue() as Data
        var deadKeys: UInt32 = 0
        var chars = [UniChar](repeating: 0, count: 4)
        var length = 0
        data.withUnsafeBytes { raw in
            guard let layout = raw.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return }
            UCKeyTranslate(layout, UInt16(code), UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()),
                           OptionBits(kUCKeyTranslateNoDeadKeysBit), &deadKeys, 4, &length, &chars)
        }
        return String(utf16CodeUnits: chars, count: length).uppercased()
    }
}

/// User settings, stored in UserDefaults.
@MainActor @Observable
final class Preferences {
    static let shared = Preferences()
    @ObservationIgnored private let defaults = UserDefaults.standard
    /// Called when a hotkey changes so they can be registered again.
    @ObservationIgnored var onHotkeysChanged: (() -> Void)?

    var captureHotkey: Hotkey { didSet { store(captureHotkey, "captureHotkey"); onHotkeysChanged?() } }
    var repeatHotkey: Hotkey { didSet { store(repeatHotkey, "repeatHotkey"); onHotkeysChanged?() } }
    var pixelsFirst: Bool { didSet { defaults.set(pixelsFirst, forKey: "pixelsFirst") } }
    var playSound: Bool { didSet { defaults.set(playSound, forKey: "playSound") } }
    var showPreview: Bool { didSet { defaults.set(showPreview, forKey: "showPreview") } }

    private init() {
        func load(_ key: String) -> Hotkey? {
            UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(Hotkey.self, from: $0) }
        }
        captureHotkey = load("captureHotkey") ?? .defaultCapture
        repeatHotkey = load("repeatHotkey") ?? .defaultRepeat
        pixelsFirst = defaults.bool(forKey: "pixelsFirst")
        playSound = defaults.object(forKey: "playSound") as? Bool ?? true
        showPreview = defaults.object(forKey: "showPreview") as? Bool ?? true
    }

    private func store(_ hotkey: Hotkey, _ key: String) {
        defaults.set(try? JSONEncoder().encode(hotkey), forKey: key)
    }

    var usesSystemShortcut: Bool { captureHotkey == .systemArea }
}

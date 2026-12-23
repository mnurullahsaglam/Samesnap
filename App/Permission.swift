import AppKit

@MainActor
enum Permission {
    /// True when Screen Recording is allowed. Otherwise asks once and explains.
    static func ensureScreenRecording() -> Bool {
        if CGPreflightScreenCaptureAccess() { return true }
        if !CGRequestScreenCaptureAccess() {
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = "Samesnap needs Screen Recording access"
            alert.informativeText = "Allow Samesnap in System Settings › Privacy & Security › Screen & System Audio Recording, then press the hotkey again. Screenshots stay on your Mac."
            alert.addButton(withTitle: "Open System Settings")
            alert.addButton(withTitle: "Later")
            if alert.runModal() == .alertFirstButtonReturn {
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
            }
        }
        return CGPreflightScreenCaptureAccess()
    }
}

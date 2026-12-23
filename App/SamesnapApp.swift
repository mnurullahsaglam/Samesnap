import SwiftUI

@main
struct SamesnapApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Bindable private var prefs = Preferences.shared

    var body: some Scene {
        MenuBarExtra("Samesnap", systemImage: "viewfinder") {
            Button("Capture   \(prefs.captureHotkey.display)") { appDelegate.coordinator.capture() }
            Button("Repeat Last Box   \(prefs.repeatHotkey.display)") { appDelegate.coordinator.repeatCapture() }
            Divider()
            SettingsLink { Text("Settings…") }
                .keyboardShortcut(",")
            Button("Quit Samesnap") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
        Settings {
            SettingsView(coordinator: appDelegate.coordinator)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let coordinator = CaptureCoordinator()
    private let hotkeys = HotkeyManager()

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        if SelfTest.requested { SelfTest.run(); return }
        #endif
        registerHotkeys()
        Preferences.shared.onHotkeysChanged = { [weak self] in self?.registerHotkeys() }
    }

    private func registerHotkeys() {
        let prefs = Preferences.shared
        hotkeys.register(.capture, keyCode: prefs.captureHotkey.keyCode, modifiers: prefs.captureHotkey.flags) { [coordinator] in
            coordinator.capture()
        }
        hotkeys.register(.repeatCapture, keyCode: prefs.repeatHotkey.keyCode, modifiers: prefs.repeatHotkey.flags) { [coordinator] in
            coordinator.repeatCapture()
        }
    }
}

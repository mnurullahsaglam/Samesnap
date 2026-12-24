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
            Button("Welcome…") { appDelegate.showWelcome() }
            OpenSettingsButton()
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
    private let welcome = WelcomeWindow()

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        if SelfTest.requested { SelfTest.run(); return }
        #endif
        registerHotkeys()
        Preferences.shared.onHotkeysChanged = { [weak self] in self?.registerHotkeys() }
        if WelcomeWindow.needed { welcome.show() }
    }

    func showWelcome() { welcome.show() }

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

/// Menu bar apps are not active when their menu is used, so a plain SettingsLink opens
/// the window behind the front app. Activate first, then bring the window forward.
private struct OpenSettingsButton: View {
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Button("Settings…") {
            NSApp.activate(ignoringOtherApps: true)
            openSettings()
            Task { @MainActor in
                // The window exists only after openSettings runs; raise it on the next turn.
                try? await Task.sleep(for: .milliseconds(50))
                for window in NSApp.windows where window.identifier?.rawValue.contains("Settings") == true
                    || window.title.contains("Settings") {
                    window.level = .normal
                    window.makeKeyAndOrderFront(nil)
                    window.orderFrontRegardless()
                }
            }
        }
        .keyboardShortcut(",")
    }
}

import SwiftUI

@main
struct SamesnapApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("Samesnap", systemImage: "viewfinder") {
            Button("Capture") { appDelegate.coordinator.capture() }
                .keyboardShortcut("4", modifiers: [.control, .shift])
            Button("Repeat Last Box") { appDelegate.coordinator.repeatCapture() }
                .keyboardShortcut("r", modifiers: [.control, .shift])
            Divider()
            SettingsLink { Text("Settings…") }
                .keyboardShortcut(",")
            Button("Quit Samesnap") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
        Settings {
            Text("Settings come in the next step.")
                .padding(40)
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
        hotkeys.register(.capture, keyCode: HotkeyManager.KeyCode.four, modifiers: [.control, .shift]) { [coordinator] in
            coordinator.capture()
        }
        hotkeys.register(.repeatCapture, keyCode: HotkeyManager.KeyCode.r, modifiers: [.control, .shift]) { [coordinator] in
            coordinator.repeatCapture()
        }
    }
}

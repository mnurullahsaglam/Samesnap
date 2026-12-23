import AppKit
import SwiftUI

/// First-launch window: what the hotkeys do and the Screen Recording permission.
@MainActor
final class WelcomeWindow {
    private var window: NSWindow?

    static var needed: Bool { !UserDefaults.standard.bool(forKey: "welcomed") }

    func show() {
        let view = WelcomeView { [weak self] in
            UserDefaults.standard.set(true, forKey: "welcomed")
            self?.window?.close()
            self?.window = nil
        }
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.title = "Welcome to Samesnap"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        self.window = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}

private struct WelcomeView: View {
    let done: () -> Void
    @State private var allowed = CGPreflightScreenCaptureAccess()
    private let prefs = Preferences.shared
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Samesnap").font(.title2.bold())
                    Text("Screenshots that remember your box.").foregroundStyle(.secondary)
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                row(prefs.captureHotkey.display, "Freeze the screen and select the front window, or the box you used last time for that app at that window size. Adjust, then Return copies it.")
                row(prefs.repeatHotkey.display, "Copy the remembered box straight away.")
                row("Tab", "Type an exact size while the box is showing.")
            }
            Divider()
            HStack {
                Image(systemName: allowed ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .foregroundStyle(allowed ? .green : .orange)
                Text(allowed ? "Screen Recording is allowed." : "Samesnap needs Screen Recording access to take screenshots.")
                Spacer()
                if !allowed {
                    Button("Allow…") {
                        if !CGRequestScreenCaptureAccess() {
                            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!)
                        }
                    }
                }
            }
            Text("Samesnap lives in the menu bar. Hotkeys and ⌘⇧4 are in Settings.")
                .font(.callout).foregroundStyle(.secondary)
            HStack {
                Spacer()
                Button("Done", action: done).keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 460)
        .onReceive(timer) { _ in allowed = CGPreflightScreenCaptureAccess() }
    }

    private func row(_ key: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(key).font(.system(.body, design: .rounded).weight(.semibold))
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 6))
                .frame(width: 70, alignment: .leading)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }
}

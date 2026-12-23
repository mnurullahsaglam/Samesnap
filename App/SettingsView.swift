import AppKit
import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @Bindable var prefs = Preferences.shared
    let coordinator: CaptureCoordinator
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var rememberedCount = 0

    var body: some View {
        Form {
            Section("Hotkeys") {
                LabeledContent("Capture") { HotkeyRecorder(hotkey: $prefs.captureHotkey) }
                LabeledContent("Repeat last box") { HotkeyRecorder(hotkey: $prefs.repeatHotkey) }
                Toggle("Use ⌘⇧4 for Capture", isOn: Binding(
                    get: { prefs.usesSystemShortcut },
                    set: { on in
                        prefs.captureHotkey = on ? .systemArea : .defaultCapture
                        if on { openKeyboardShortcuts() }
                    }
                ))
                if prefs.usesSystemShortcut {
                    Text("macOS also uses ⌘⇧4. In System Settings › Keyboard › Keyboard Shortcuts › Screenshots, untick “Capture picture of selected area”. Tick it again if you turn this off.")
                        .font(.callout).foregroundStyle(.secondary)
                    Button("Open Keyboard Shortcuts…", action: openKeyboardShortcuts)
                }
            }
            Section("Capture") {
                Picker("Size label", selection: $prefs.pixelsFirst) {
                    Text("Points first").tag(false)
                    Text("Pixels first").tag(true)
                }
                Toggle("Play sound", isOn: $prefs.playSound)
                Toggle("Show preview after capture", isOn: $prefs.showPreview)
                Toggle("Also save to folder", isOn: Binding(
                    get: { prefs.saveToFolder },
                    set: { on in
                        if on && prefs.folderBookmark == nil { prefs.chooseFolder() } else { prefs.saveToFolder = on }
                    }
                ))
                if prefs.saveToFolder {
                    LabeledContent("Folder") {
                        HStack {
                            Text(prefs.folderName ?? "None").foregroundStyle(.secondary)
                            Button("Change…") { prefs.chooseFolder() }
                        }
                    }
                }
            }
            Section("General") {
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, on in
                        do { on ? try SMAppService.mainApp.register() : try SMAppService.mainApp.unregister() }
                        catch { launchAtLogin = SMAppService.mainApp.status == .enabled }
                    }
                LabeledContent("Remembered boxes") {
                    HStack {
                        Text("\(rememberedCount)").monospacedDigit()
                        Button("Forget All") {
                            coordinator.forgetAll()
                            rememberedCount = coordinator.memory.count
                        }
                        .disabled(rememberedCount == 0)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize()
        .onAppear { rememberedCount = coordinator.memory.count }
    }

    private func openKeyboardShortcuts() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension")!)
    }
}

/// Click, then press a combo with at least one of ⌘ ⌃ ⌥. Esc cancels.
struct HotkeyRecorder: View {
    @Binding var hotkey: Hotkey
    @State private var recording = false
    @State private var monitor: Any?

    var body: some View {
        Button(recording ? "Press keys…" : hotkey.display) {
            recording ? stop() : start()
        }
        .frame(minWidth: 110)
        .onDisappear(perform: stop)
    }

    private func start() {
        recording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 { stop(); return nil }
            let flags = event.modifierFlags.intersection([.command, .control, .option, .shift])
            guard !flags.intersection([.command, .control, .option]).isEmpty else { NSSound.beep(); return nil }
            hotkey = Hotkey(keyCode: UInt32(event.keyCode), flags: flags)
            stop()
            return nil
        }
    }

    private func stop() {
        recording = false
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}

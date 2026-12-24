import AppKit
import SamesnapCore

/// Runs one capture: front window, frozen stills, overlay, crop, clipboard.
@MainActor
final class CaptureCoordinator {
    private(set) var memory = RegionMemory()
    private let storeURL: URL
    private var session: OverlaySession?
    private var busy = false
    private let preview = PreviewPanel()

    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Samesnap", isDirectory: true)
        try? FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        storeURL = support.appendingPathComponent("memory.json")
        if let data = try? Data(contentsOf: storeURL), let saved = try? RegionMemory(data: data) {
            memory = saved
        }
    }

    /// Capture hotkey: freeze, show the box, let the user adjust.
    func capture() {
        if let session { session.finish(); return } // second press while open: take it
        start(interactive: true)
    }

    /// Repeat hotkey: take the remembered box at once; no memory means a normal capture.
    func repeatCapture() {
        guard session == nil else { return }
        start(interactive: false)
    }

    private func start(interactive: Bool) {
        preview.hide() // never freeze our own thumbnail into the next shot
        guard !busy, Permission.ensureScreenRecording() else { return }
        busy = true
        let target = ScreenGrabber.frontWindow()
        Task {
            defer { busy = false }
            let displays: [FrozenDisplay]
            do {
                displays = try await ScreenGrabber.freezeDisplays()
            } catch {
                NSSound.beep()
                return
            }
            guard !displays.isEmpty else { return }

            if !interactive, let box = memory.rememberedBox(bundleID: target.bundleID, window: target.frame) {
                deliver(box: box, target: target, displays: displays)
                return
            }
            presentOverlay(target: target, displays: displays)
        }
    }

    private func presentOverlay(target: TargetWindow, displays: [FrozenDisplay]) {
        let session = OverlaySession(
            box: memory.startingBox(bundleID: target.bundleID, window: target.frame),
            window: target.frame,
            displays: displays,
            pixelsFirst: Preferences.shared.pixelsFirst,
            remembered: memory.rememberedBox(bundleID: target.bundleID, window: target.frame) != nil
        )
        session.onFinish = { [weak self] box in
            self?.endSession(restoring: target.app)
            self?.deliver(box: box, target: target, displays: displays)
        }
        session.onCancel = { [weak self] in
            self?.endSession(restoring: target.app)
        }
        self.session = session
        session.show()
    }

    private func endSession(restoring app: NSRunningApplication?) {
        session?.close()
        session = nil
        app?.activate()
    }

    private func deliver(box: CGRect, target: TargetWindow, displays: [FrozenDisplay]) {
        guard box.width >= 1, box.height >= 1,
              let (image, scale) = ScreenGrabber.crop(box, from: displays)
        else { NSSound.beep(); return }
        Clipboard.copy(image, scale: scale)
        if Preferences.shared.playSound { ShutterSound.play() }
        if Preferences.shared.saveToFolder { FileSaver.save(image, scale: scale) }
        if Preferences.shared.showPreview { preview.show(image, scale: scale, near: box) }
        record(box: box, bundleID: target.bundleID, window: target.frame)
    }

    func record(box: CGRect, bundleID: String, window: CGRect) {
        memory.record(box: box, bundleID: bundleID, window: window)
        save()
    }

    func forgetAll() {
        memory.forgetAll()
        save()
    }

    private func save() {
        try? memory.encoded().write(to: storeURL, options: .atomic)
    }
}

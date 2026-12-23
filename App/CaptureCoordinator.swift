import AppKit
import SamesnapCore

/// Runs one capture: front window, frozen stills, overlay, crop, clipboard.
/// The overlay and ScreenCaptureKit steps are the next build step; for now this
/// holds the region memory and its storage so the flow has a home.
@MainActor
final class CaptureCoordinator {
    private(set) var memory = RegionMemory()
    private let storeURL: URL

    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Samesnap", isDirectory: true)
        try? FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        storeURL = support.appendingPathComponent("memory.json")
        if let data = try? Data(contentsOf: storeURL), let saved = try? RegionMemory(data: data) {
            memory = saved
        }
    }

    func capture() {
        NSSound.beep() // placeholder until the overlay lands
    }

    func repeatCapture() {
        capture()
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

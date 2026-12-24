#if DEBUG
import AppKit
import SamesnapCore
import SwiftUI

/// `Samesnap --selftest`: runs the real capture path without user input and writes
/// results into the app's temporary folder, then quits. Debug builds only.
@MainActor
enum SelfTest {
    static var requested: Bool { CommandLine.arguments.contains("--selftest") }

    static func run() {
        Task {
            let args = CommandLine.arguments
            let i = args.firstIndex(of: "--selftest")!
            let out = i + 1 < args.count
                ? URL(fileURLWithPath: args[i + 1], isDirectory: true)
                : FileManager.default.temporaryDirectory.appendingPathComponent("selftest", isDirectory: true)
            try? FileManager.default.removeItem(at: out)
            try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
            var log: [String] = []
            defer {
                try? log.joined(separator: "\n").write(to: out.appendingPathComponent("log.txt"), atomically: true, encoding: .utf8)
                print(log.joined(separator: "\n"))
                exit(0)
            }

            let target = ScreenGrabber.frontWindow()
            log.append("front: \(target.bundleID) frame=\(target.frame)")
            guard let displays = try? await ScreenGrabber.freezeDisplays() else { log.append("FAIL freeze"); return }
            for d in displays {
                log.append("display: frame=\(d.still.frame) scale=\(d.scale) image=\(d.still.image.width)x\(d.still.image.height)")
            }

            // 1. Full window crop.
            if let (image, scale) = ScreenGrabber.crop(target.frame, from: displays),
               let png = Clipboard.pngData(image, scale: scale) {
                try? png.write(to: out.appendingPathComponent("window.png"))
                log.append("window crop: \(image.width)x\(image.height) @\(scale)")
            } else { log.append("FAIL window crop") }

            // 2. Smaller box, remembered, comes back for same window size.
            var memory = RegionMemory()
            let box = CGRect(x: target.frame.minX + 20, y: target.frame.minY + 20,
                             width: max(1, target.frame.width * 0.6).rounded(), height: max(1, target.frame.height * 0.5).rounded())
            memory.record(box: box, bundleID: target.bundleID, window: target.frame)
            let again = memory.startingBox(bundleID: target.bundleID, window: ScreenGrabber.frontWindow().frame)
            log.append(again == box ? "memory: PASS \(again)" : "memory: FAIL got \(again) want \(box)")

            // 3. Box beyond the window.
            let wide = target.frame.insetBy(dx: -60, dy: -60)
            if let (image, scale) = ScreenGrabber.crop(wide, from: displays),
               let png = Clipboard.pngData(image, scale: scale) {
                try? png.write(to: out.appendingPathComponent("beyond.png"))
                log.append("beyond crop: \(image.width)x\(image.height)")
            }

            // 4. Clipboard round trip.
            if let (image, scale) = ScreenGrabber.crop(box, from: displays) {
                Clipboard.copy(image, scale: scale)
                let back = NSPasteboard.general.data(forType: .png).flatMap { NSBitmapImageRep(data: $0) }
                log.append(back?.pixelsWide == image.width ? "clipboard: PASS \(image.width)x\(image.height)" : "clipboard: FAIL")
            }

            // 5. Overlay rendering, as the user would see it.
            let session = OverlaySession(box: box, window: target.frame, displays: displays, pixelsFirst: false, remembered: true)
            if let display = displays.first(where: { $0.still.frame.intersects(box) }) {
                let view = OverlayView(session: session, display: display)
                if let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                    view.cacheDisplay(in: view.bounds, to: rep)
                    try? rep.representation(using: .png, properties: [:])?.write(to: out.appendingPathComponent("overlay.png"))
                    log.append("overlay render: \(rep.pixelsWide)x\(rep.pixelsHigh)")
                }
            }
            // 5b. Save to folder through a security-scoped bookmark.
            let prefs = Preferences.shared
            let (oldOn, oldMark) = (prefs.saveToFolder, prefs.folderBookmark)
            let folder = out.appendingPathComponent("saved", isDirectory: true)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            prefs.folderBookmark = try? folder.bookmarkData(options: .withSecurityScope)
            if let (image, scale) = ScreenGrabber.crop(box, from: displays) { FileSaver.save(image, scale: scale) }
            let saved = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
            log.append(saved.count == 1 ? "save to folder: PASS \(saved[0])" : "save to folder: FAIL \(saved)")
            (prefs.saveToFolder, prefs.folderBookmark) = (oldOn, oldMark)

            // 6. Settings window rendering.
            let host = NSHostingView(rootView: SettingsView(coordinator: CaptureCoordinator()))
            host.frame = CGRect(origin: .zero, size: host.fittingSize)
            let window = NSWindow(contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false)
            window.contentView = host
            host.layoutSubtreeIfNeeded()
            if let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) {
                host.cacheDisplay(in: host.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: out.appendingPathComponent("settings.png"))
                log.append("settings render: \(rep.pixelsWide)x\(rep.pixelsHigh)")
            }
            log.append("hotkey names: \(Hotkey.defaultCapture.display) \(Hotkey.defaultRepeat.display) \(Hotkey.systemArea.display)")
            log.append("label: \(BoxEditing.sizeLabel(box, scale: session.labelScale, pixelsFirst: false))")
        }
    }
}
#endif

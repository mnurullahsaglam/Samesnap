import AppKit
import ScreenCaptureKit
import SamesnapCore

/// The window the capture starts from.
struct TargetWindow {
    /// Memory key owner: the app's bundle ID, or "display" when no app window is in front.
    let bundleID: String
    /// Window frame in global coordinates (points, top-left origin).
    let frame: CGRect
    let app: NSRunningApplication?
}

/// One frozen display.
struct FrozenDisplay {
    let still: Compositor.Still
    let scale: CGFloat
    let screen: NSScreen
}

enum ScreenGrabber {
    static var primaryHeight: CGFloat {
        NSScreen.screens.first?.frame.height ?? 0
    }

    static func globalFrame(of screen: NSScreen) -> CGRect {
        ScreenGeometry.globalRect(fromAppKit: screen.frame, primaryHeight: primaryHeight)
    }

    static func displayID(of screen: NSScreen) -> CGDirectDisplayID? {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber).map { CGDirectDisplayID($0.uint32Value) }
    }

    /// Front app's frontmost normal window. Uses CGWindowList, which is ordered front to
    /// back and gives bounds without Accessibility permission.
    @MainActor
    static func frontWindow() -> TargetWindow {
        let ownPID = ProcessInfo.processInfo.processIdentifier
        // When Samesnap itself is in front (Settings open), take the topmost other window.
        let frontmost = NSWorkspace.shared.frontmostApplication
        let front = frontmost?.processIdentifier == ownPID ? nil : frontmost
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []

        for info in list {
            guard let pid = info[kCGWindowOwnerPID as String] as? pid_t, pid != ownPID,
                  (info[kCGWindowLayer as String] as? Int) == 0,
                  (info[kCGWindowAlpha as String] as? Double ?? 1) > 0,
                  let boundsDict = info[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: boundsDict),
                  bounds.width >= 40, bounds.height >= 40
            else { continue }
            if let front, pid != front.processIdentifier { continue }
            let app = NSRunningApplication(processIdentifier: pid)
            return TargetWindow(bundleID: app?.bundleIdentifier ?? "pid.\(pid)", frame: bounds, app: app)
        }

        // No window for the front app: use the display under the mouse.
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.screens[0]
        return TargetWindow(bundleID: "display", frame: globalFrame(of: screen), app: front)
    }

    /// Still of every display, taken before any overlay is shown.
    @MainActor
    static func freezeDisplays() async throws -> [FrozenDisplay] {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        var result: [FrozenDisplay] = []
        for screen in NSScreen.screens {
            guard let id = displayID(of: screen),
                  let display = content.displays.first(where: { $0.displayID == id })
            else { continue }
            let scale = screen.backingScaleFactor
            let config = SCStreamConfiguration()
            config.width = Int(screen.frame.width * scale)
            config.height = Int(screen.frame.height * scale)
            config.showsCursor = false
            config.captureResolution = .best
            let filter = SCContentFilter(display: display, excludingWindows: [])
            let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
            result.append(FrozenDisplay(still: .init(image: image, frame: globalFrame(of: screen)), scale: scale, screen: screen))
        }
        return result
    }

    static func crop(_ box: CGRect, from displays: [FrozenDisplay]) -> (image: CGImage, scale: CGFloat)? {
        let scale = ScreenGeometry.outputScale(for: box, displays: displays.map { ($0.still.frame, $0.scale) })
        guard let image = Compositor.crop(box, from: displays.map(\.still), scale: scale) else { return nil }
        return (image, scale)
    }
}

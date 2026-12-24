import AppKit
import SamesnapCore

/// Shared state for one capture across every display's overlay panel.
@MainActor
final class OverlaySession {
    var box: CGRect { didSet { views.forEach { $0.needsDisplay = true } } }
    let window: CGRect
    let displays: [FrozenDisplay]
    let pixelsFirst: Bool
    /// The starting box came from memory (not the window).
    let remembered: Bool
    var onFinish: ((CGRect) -> Void)?
    var onCancel: (() -> Void)?
    /// Non-nil while the user types an exact size after pressing Tab.
    var typedSize: String? { didSet { views.forEach { $0.needsDisplay = true } } }
    fileprivate var views: [OverlayView] = []
    private var panels: [OverlayPanel] = []

    init(box: CGRect, window: CGRect, displays: [FrozenDisplay], pixelsFirst: Bool, remembered: Bool = false) {
        self.remembered = remembered
        self.box = box
        self.window = window
        self.displays = displays
        self.pixelsFirst = pixelsFirst
    }

    func show() {
        for display in displays {
            let panel = OverlayPanel(screen: display.screen)
            let view = OverlayView(session: self, display: display)
            panel.contentView = view
            views.append(view)
            panels.append(panel)
            panel.orderFrontRegardless()
        }
        // Key panel: the one holding the box, so keys work right away.
        let keyIndex = displays.firstIndex { $0.still.frame.contains(CGPoint(x: box.midX, y: box.midY)) } ?? 0
        NSApp.activate(ignoringOtherApps: true)
        panels[keyIndex].makeKeyAndOrderFront(nil)
        panels[keyIndex].makeFirstResponder(views[keyIndex])
        NSCursor.crosshair.push()
    }

    func close() {
        NSCursor.pop()
        panels.forEach { $0.orderOut(nil) }
        panels.removeAll()
        views.removeAll()
    }

    func finish() { onFinish?(box.standardized) }
    func cancel() { onCancel?() }

    /// Scale of the display under the box centre, for the size label.
    var labelScale: CGFloat {
        ScreenGeometry.outputScale(for: box, displays: displays.map { ($0.still.frame, $0.scale) })
    }
}

final class OverlayPanel: NSPanel {
    init(screen: NSScreen) {
        super.init(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        setFrame(screen.frame, display: false)
        level = .screenSaver
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isOpaque = true
        backgroundColor = .black
        hasShadow = false
        isReleasedWhenClosed = false
        animationBehavior = .none
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor
final class OverlayView: NSView {
    private unowned let session: OverlaySession
    private let display: FrozenDisplay
    private let image: NSImage
    /// This display's frame in global coordinates.
    private let origin: CGPoint

    private enum Drag {
        case handle(BoxEditing.Handle, start: CGRect)
        case move(grab: CGPoint, start: CGRect)
        case draw(anchor: CGPoint, previous: CGRect)
    }
    private var drag: Drag?

    init(session: OverlaySession, display: FrozenDisplay) {
        self.session = session
        self.display = display
        self.origin = display.still.frame.origin
        self.image = NSImage(cgImage: display.still.image, size: display.still.frame.size)
        super.init(frame: CGRect(origin: .zero, size: display.still.frame.size))
    }

    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // MARK: Coordinates

    private func local(_ rect: CGRect) -> CGRect { rect.offsetBy(dx: -origin.x, dy: -origin.y) }

    private func globalPoint(_ event: NSEvent) -> CGPoint {
        let p = convert(event.locationInWindow, from: nil)
        return CGPoint(x: p.x + origin.x, y: p.y + origin.y)
    }

    // MARK: Drawing

    override func draw(_ dirtyRect: NSRect) {
        image.draw(in: bounds, from: .zero, operation: .copy, fraction: 1, respectFlipped: true, hints: nil)

        let box = local(session.box.standardized)
        let dim = NSBezierPath(rect: bounds)
        dim.append(NSBezierPath(rect: box))
        dim.windingRule = .evenOdd
        NSColor.black.withAlphaComponent(0.45).setFill()
        dim.fill()

        // Window outline, faint and dashed.
        let windowPath = NSBezierPath(rect: local(session.window).insetBy(dx: 0.5, dy: 0.5))
        windowPath.setLineDash([4, 4], count: 2, phase: 0)
        windowPath.lineWidth = 1
        NSColor.white.withAlphaComponent(0.5).setStroke()
        windowPath.stroke()

        // Box border: dark outside, white inside, readable on any background.
        NSColor.black.withAlphaComponent(0.6).setStroke()
        let outer = NSBezierPath(rect: box.insetBy(dx: -1, dy: -1))
        outer.lineWidth = 1
        outer.stroke()
        NSColor.white.setStroke()
        let inner = NSBezierPath(rect: box.insetBy(dx: 0, dy: 0))
        inner.lineWidth = 1
        inner.stroke()

        for handle in BoxEditing.Handle.allCases {
            let rect = handleRect(handle, in: box)
            NSColor.white.setFill()
            NSBezierPath(rect: rect).fill()
            NSColor.black.withAlphaComponent(0.6).setStroke()
            NSBezierPath(rect: rect).stroke()
        }

        let label = drawLabel(for: box)
        if display.still.frame.contains(CGPoint(x: session.box.midX, y: session.box.midY)) { drawHint(avoiding: label) }
    }

    @discardableResult
    private func drawLabel(for box: CGRect) -> CGRect {
        let text = session.typedSize.map { "Size: \($0)▏  (W x H pt, Return)" }
            ?? (BoxEditing.sizeLabel(session.box.standardized, scale: session.labelScale, pixelsFirst: session.pixelsFirst)
                + (session.remembered && session.box.standardized != session.window ? "   ·   Remembered box, W for window" : ""))
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium),
            .foregroundColor: NSColor.white,
        ]
        let size = (text as NSString).size(withAttributes: attrs)
        let pill = CGSize(width: size.width + 14, height: size.height + 6)
        var y = box.maxY + 8
        if y + pill.height > bounds.maxY - 4 { y = box.minY - pill.height - 8 }
        if y < 4 { y = box.minY + 8 }
        let x = min(max(box.midX - pill.width / 2, 4), bounds.maxX - pill.width - 4)
        let rect = CGRect(origin: CGPoint(x: x, y: y), size: pill)
        NSColor.black.withAlphaComponent(0.75).setFill()
        NSBezierPath(roundedRect: rect, xRadius: 6, yRadius: 6).fill()
        (text as NSString).draw(at: CGPoint(x: rect.minX + 7, y: rect.minY + 3), withAttributes: attrs)
        return rect
    }

    /// Key hints at the bottom of the screen, or at the top when the label is down there.
    private func drawHint(avoiding label: CGRect) {
        let text = "Return copy   Esc cancel   W window   Tab type size   ⌘ drag no snap   ←↑↓→ move   ⌥ resize   ⇧ ×10"
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11, weight: .regular),
            .foregroundColor: NSColor.white.withAlphaComponent(0.85),
        ]
        let size = (text as NSString).size(withAttributes: attrs)
        var rect = CGRect(x: bounds.midX - size.width / 2 - 10, y: bounds.maxY - size.height - 26,
                          width: size.width + 20, height: size.height + 8)
        if rect.insetBy(dx: 0, dy: -6).intersects(label) { rect.origin.y = 40 }
        NSColor.black.withAlphaComponent(0.75).setFill()
        NSBezierPath(roundedRect: rect, xRadius: 7, yRadius: 7).fill()
        (text as NSString).draw(at: CGPoint(x: rect.minX + 10, y: rect.minY + 4), withAttributes: attrs)
    }

    private func handleRect(_ handle: BoxEditing.Handle, in box: CGRect) -> CGRect {
        let p: CGPoint
        switch handle {
        case .topLeft: p = CGPoint(x: box.minX, y: box.minY)
        case .top: p = CGPoint(x: box.midX, y: box.minY)
        case .topRight: p = CGPoint(x: box.maxX, y: box.minY)
        case .right: p = CGPoint(x: box.maxX, y: box.midY)
        case .bottomRight: p = CGPoint(x: box.maxX, y: box.maxY)
        case .bottom: p = CGPoint(x: box.midX, y: box.maxY)
        case .bottomLeft: p = CGPoint(x: box.minX, y: box.maxY)
        case .left: p = CGPoint(x: box.minX, y: box.midY)
        }
        return CGRect(x: p.x - 3.5, y: p.y - 3.5, width: 7, height: 7)
    }

    // MARK: Mouse

    override func mouseDown(with event: NSEvent) {
        let p = globalPoint(event)
        let box = session.box.standardized
        if event.clickCount == 2, box.contains(p) { session.finish(); return }

        let globalBox = box
        if let handle = BoxEditing.Handle.allCases.first(where: {
            handleRect($0, in: globalBox).insetBy(dx: -5, dy: -5).contains(p)
        }) {
            drag = .handle(handle, start: box)
        } else if box.contains(p) {
            drag = .move(grab: p, start: box)
        } else {
            drag = .draw(anchor: p, previous: box)
        }
    }

    override func mouseDragged(with event: NSEvent) {
        let p = globalPoint(event)
        let snaps = !event.modifierFlags.contains(.command) // hold ⌘ for free movement
        let window = session.window
        switch drag {
        case .handle(let handle, let start):
            // Always from the box at mouse-down, so the opposite edge stays anchored.
            let point = snaps ? Snapping.handlePoint(p, handle: handle, window: window) : p
            session.box = BoxEditing.drag(start, handle: handle, to: point)
        case .move(let grab, let start):
            let moved = BoxEditing.move(start, dx: (p.x - grab.x).rounded(), dy: (p.y - grab.y).rounded())
            session.box = snaps ? Snapping.move(moved, window: window) : moved
        case .draw(let anchor, _):
            let drawn = BoxEditing.box(from: anchor, to: p)
            session.box = snaps ? Snapping.drawn(drawn, window: window) : drawn
        case nil:
            break
        }
    }

    override func mouseUp(with event: NSEvent) {
        if case .draw(_, let previous) = drag, session.box.width < 3 || session.box.height < 3 {
            session.box = previous // a click outside the box changes nothing
        }
        session.box = session.box.standardized.integral
        drag = nil
    }

    // MARK: Keys

    override func keyDown(with event: NSEvent) {
        if let typed = session.typedSize {
            switch Int(event.keyCode) {
            case 36, 76: // Return: apply
                if let box = SizeEntry.apply(typed, to: session.box.standardized) { session.box = box } else { NSSound.beep() }
                session.typedSize = nil
            case 53, 48: session.typedSize = nil // Esc or Tab: stop typing
            case 51: session.typedSize = String(typed.dropLast()) // Delete
            default:
                let chars = (event.characters ?? "").filter { "0123456789x× ".contains($0) }
                if chars.isEmpty { NSSound.beep() } else { session.typedSize = typed + chars }
            }
            return
        }
        let step: CGFloat = event.modifierFlags.contains(.shift) ? 10 : 1
        let resize = event.modifierFlags.contains(.option)
        var delta: CGPoint?
        switch Int(event.keyCode) {
        case 36, 76, 49: session.finish(); return          // Return, Enter, Space
        case 53: session.cancel(); return                  // Esc
        case 13: session.box = session.window; return      // W
        case 48: session.typedSize = ""; return            // Tab: type a size
        case 123: delta = CGPoint(x: -step, y: 0)
        case 124: delta = CGPoint(x: step, y: 0)
        case 125: delta = CGPoint(x: 0, y: step)
        case 126: delta = CGPoint(x: 0, y: -step)
        default: super.keyDown(with: event); return
        }
        guard let delta else { return }
        session.box = resize
            ? BoxEditing.resize(session.box.standardized, dw: delta.x, dh: delta.y)
            : BoxEditing.move(session.box.standardized, dx: delta.x, dy: delta.y)
    }

    override func cancelOperation(_ sender: Any?) { session.cancel() }
}

import AppKit

/// Small thumbnail in the corner after a capture. Click dismisses it.
@MainActor
final class PreviewPanel {
    private var panel: NSPanel?
    private var hideTask: Task<Void, Never>?

    func show(_ image: CGImage, scale: CGFloat, near box: CGRect) {
        hide()
        let pointSize = CGSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale)
        let fit = min(220 / pointSize.width, 160 / pointSize.height, 1)
        let size = CGSize(width: max(40, pointSize.width * fit), height: max(30, pointSize.height * fit))

        let primary = ScreenGrabber.primaryHeight
        let center = ScreenGeometry_appKitPoint(CGPoint(x: box.midX, y: box.midY), primaryHeight: primary)
        let screen = NSScreen.screens.first { NSMouseInRect(center, $0.frame, false) } ?? NSScreen.main ?? NSScreen.screens[0]
        let visible = screen.visibleFrame
        let frame = CGRect(x: visible.maxX - size.width - 20, y: visible.minY + 20, width: size.width, height: size.height)

        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        let view = ThumbnailView(frame: CGRect(origin: .zero, size: size))
        view.image = NSImage(cgImage: image, size: pointSize)
        view.onClick = { [weak self] in self?.hide() }
        panel.contentView = view
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { $0.duration = 0.15; panel.animator().alphaValue = 1 }
        self.panel = panel

        hideTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            self?.hide()
        }
    }

    func hide() {
        hideTask?.cancel()
        panel?.orderOut(nil)
        panel = nil
    }
}

private func ScreenGeometry_appKitPoint(_ p: CGPoint, primaryHeight: CGFloat) -> CGPoint {
    CGPoint(x: p.x, y: primaryHeight - p.y)
}

private final class ThumbnailView: NSView {
    var image: NSImage?
    var onClick: (() -> Void)?

    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds, xRadius: 8, yRadius: 8)
        path.addClip()
        NSColor.windowBackgroundColor.setFill()
        bounds.fill()
        image?.draw(in: bounds)
        NSColor.white.withAlphaComponent(0.6).setStroke()
        path.lineWidth = 2
        path.stroke()
    }

    override func mouseDown(with event: NSEvent) { onClick?() }
}

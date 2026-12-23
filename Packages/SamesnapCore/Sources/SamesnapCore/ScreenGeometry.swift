import CoreGraphics

/// Converts between AppKit screen coordinates (origin bottom-left of the primary
/// display, y up) and global display coordinates (origin top-left of the primary
/// display, y down), which ScreenCaptureKit and CGWindowList use.
public enum ScreenGeometry {
    public static func globalRect(fromAppKit rect: CGRect, primaryHeight: CGFloat) -> CGRect {
        CGRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    public static func appKitRect(fromGlobal rect: CGRect, primaryHeight: CGFloat) -> CGRect {
        CGRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    /// Scale to use for the output image: the highest scale among displays the box touches.
    public static func outputScale(for box: CGRect, displays: [(frame: CGRect, scale: CGFloat)]) -> CGFloat {
        displays.filter { $0.frame.intersects(box) }.map(\.scale).max() ?? displays.map(\.scale).max() ?? 1
    }
}

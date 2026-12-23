import CoreGraphics

/// A box stored relative to its window's top-left corner, in points.
/// All rects use global display coordinates with a top-left origin (y grows down),
/// matching ScreenCaptureKit window frames.
public struct SavedBox: Codable, Equatable, Sendable {
    public var offsetX: Double
    public var offsetY: Double
    public var width: Double
    public var height: Double

    public init(offsetX: Double, offsetY: Double, width: Double, height: Double) {
        self.offsetX = offsetX
        self.offsetY = offsetY
        self.width = width
        self.height = height
    }

    /// Box as it sits relative to `window`.
    public init(box: CGRect, window: CGRect) {
        self.init(
            offsetX: box.minX - window.minX,
            offsetY: box.minY - window.minY,
            width: box.width,
            height: box.height
        )
    }

    /// Place the box against a window that may have moved.
    public func rect(in window: CGRect) -> CGRect {
        CGRect(x: window.minX + offsetX, y: window.minY + offsetY, width: width, height: height)
    }
}

import CoreGraphics

/// Keyboard and handle edits on the selection box. Pure, so the overlay stays thin.
public enum BoxEditing {
    public static let minimumSide: CGFloat = 1

    public enum Handle: CaseIterable, Sendable {
        case topLeft, top, topRight, right, bottomRight, bottom, bottomLeft, left
    }

    /// Arrow keys: move by `step` points.
    public static func move(_ box: CGRect, dx: CGFloat, dy: CGFloat) -> CGRect {
        box.offsetBy(dx: dx, dy: dy)
    }

    /// Option+arrow keys: grow or shrink from the bottom-right corner.
    public static func resize(_ box: CGRect, dw: CGFloat, dh: CGFloat) -> CGRect {
        CGRect(
            x: box.minX,
            y: box.minY,
            width: max(minimumSide, box.width + dw),
            height: max(minimumSide, box.height + dh)
        )
    }

    /// Drag a handle to `point`. The opposite edge stays put; dragging past it flips.
    public static func drag(_ box: CGRect, handle: Handle, to point: CGPoint) -> CGRect {
        var minX = box.minX, maxX = box.maxX, minY = box.minY, maxY = box.maxY
        switch handle {
        case .topLeft: minX = point.x; minY = point.y
        case .top: minY = point.y
        case .topRight: maxX = point.x; minY = point.y
        case .right: maxX = point.x
        case .bottomRight: maxX = point.x; maxY = point.y
        case .bottom: maxY = point.y
        case .bottomLeft: minX = point.x; maxY = point.y
        case .left: minX = point.x
        }
        let rect = CGRect(
            x: min(minX, maxX), y: min(minY, maxY),
            width: abs(maxX - minX), height: abs(maxY - minY)
        )
        return CGRect(
            x: rect.minX, y: rect.minY,
            width: max(minimumSide, rect.width), height: max(minimumSide, rect.height)
        )
    }

    /// Box drawn from two corners.
    public static func box(from a: CGPoint, to b: CGPoint) -> CGRect {
        CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y))
    }

    /// Label text, e.g. "80 × 150 pt" or "160 × 300 px".
    public static func sizeLabel(_ box: CGRect, scale: CGFloat, pixelsFirst: Bool) -> String {
        let w = Int(box.width.rounded()), h = Int(box.height.rounded())
        let pt = "\(w) × \(h) pt"
        guard scale != 1 else { return pt }
        let px = "\(Int((box.width * scale).rounded())) × \(Int((box.height * scale).rounded())) px"
        return pixelsFirst ? "\(px)  (\(pt))" : "\(pt)  (\(px))"
    }
}

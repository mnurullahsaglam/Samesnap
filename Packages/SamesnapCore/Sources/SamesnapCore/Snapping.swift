import CoreGraphics

/// Pulls box edges onto the window's edges when they come close, so small mouse
/// slips don't leave a box a few points off the window.
public enum Snapping {
    public static let threshold: CGFloat = 8

    /// Nearest target line within `threshold`, if any.
    static func snap(_ value: CGFloat, to lines: [CGFloat], threshold: CGFloat) -> CGFloat? {
        lines.map { ($0, abs($0 - value)) }.filter { $0.1 <= threshold }.min { $0.1 < $1.1 }?.0
    }

    /// During a handle drag: snap the dragged point on the axes that handle moves.
    /// Feed the result to `BoxEditing.drag`; flipping past the opposite edge still works.
    public static func handlePoint(_ point: CGPoint, handle: BoxEditing.Handle, window: CGRect,
                                   threshold: CGFloat = threshold) -> CGPoint {
        let horizontal: Bool, vertical: Bool
        switch handle {
        case .top, .bottom: (horizontal, vertical) = (false, true)
        case .left, .right: (horizontal, vertical) = (true, false)
        default: (horizontal, vertical) = (true, true)
        }
        return CGPoint(
            x: horizontal ? snap(point.x, to: [window.minX, window.maxX], threshold: threshold) ?? point.x : point.x,
            y: vertical ? snap(point.y, to: [window.minY, window.maxY], threshold: threshold) ?? point.y : point.y
        )
    }

    /// After moving the whole box: shift it so the closest edge on each axis lands on a window edge.
    public static func move(_ box: CGRect, window: CGRect, threshold: CGFloat = threshold) -> CGRect {
        func shift(_ a: CGFloat, _ b: CGFloat, lines: [CGFloat]) -> CGFloat {
            let options = lines.flatMap { [($0 - a), ($0 - b)] }.filter { abs($0) <= threshold }
            return options.min { abs($0) < abs($1) } ?? 0
        }
        return box.offsetBy(dx: shift(box.minX, box.maxX, lines: [window.minX, window.maxX]),
                            dy: shift(box.minY, box.maxY, lines: [window.minY, window.maxY]))
    }

    /// After drawing a new box: snap every edge.
    public static func drawn(_ box: CGRect, window: CGRect, threshold: CGFloat = threshold) -> CGRect {
        let xs = [window.minX, window.maxX], ys = [window.minY, window.maxY]
        let minX = snap(box.minX, to: xs, threshold: threshold) ?? box.minX
        let maxX = snap(box.maxX, to: xs, threshold: threshold) ?? box.maxX
        let minY = snap(box.minY, to: ys, threshold: threshold) ?? box.minY
        let maxY = snap(box.maxY, to: ys, threshold: threshold) ?? box.maxY
        guard maxX - minX >= BoxEditing.minimumSide, maxY - minY >= BoxEditing.minimumSide else { return box }
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }
}

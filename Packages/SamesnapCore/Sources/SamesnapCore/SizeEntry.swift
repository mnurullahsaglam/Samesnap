import CoreGraphics

/// Parses typed sizes like "80x150", "80 150", "80×150" or "80" (width only).
public enum SizeEntry {
    public static func parse(_ text: String) -> (width: CGFloat?, height: CGFloat?)? {
        let parts = text.lowercased()
            .replacingOccurrences(of: "×", with: "x")
            .split(whereSeparator: { $0 == "x" || $0 == " " || $0 == "," })
        guard !parts.isEmpty, parts.count <= 2 else { return nil }
        let numbers = parts.map { Double($0) }
        guard numbers.allSatisfy({ $0 != nil && $0! >= 1 }) else { return nil }
        return (numbers[0].map { CGFloat($0) }, numbers.count > 1 ? numbers[1].map { CGFloat($0) } : nil)
    }

    /// Keep the top-left corner, change the size.
    public static func apply(_ text: String, to box: CGRect) -> CGRect? {
        guard let (w, h) = parse(text) else { return nil }
        return CGRect(x: box.minX, y: box.minY, width: w ?? box.width, height: h ?? box.height)
    }
}

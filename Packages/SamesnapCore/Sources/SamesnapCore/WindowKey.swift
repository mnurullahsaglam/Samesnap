import CoreGraphics

/// Identifies "this app at this window size". A resized window gets a new key.
public struct WindowKey: Hashable, Codable, Sendable {
    public let bundleID: String
    public let width: Int
    public let height: Int

    public init(bundleID: String, windowSize: CGSize) {
        self.bundleID = bundleID
        self.width = Int(windowSize.width.rounded())
        self.height = Int(windowSize.height.rounded())
    }
}

import CoreGraphics
import Foundation

/// Remembers one box per (app, window size).
public struct RegionMemory: Codable, Equatable, Sendable {
    private var entries: [WindowKey: SavedBox] = [:]

    public init() {}

    public var count: Int { entries.count }

    /// Starting box for a capture: the remembered box, or the full window.
    public func startingBox(bundleID: String, window: CGRect) -> CGRect {
        let key = WindowKey(bundleID: bundleID, windowSize: window.size)
        return entries[key]?.rect(in: window) ?? window
    }

    /// The remembered box only, for the Repeat hotkey.
    public func rememberedBox(bundleID: String, window: CGRect) -> CGRect? {
        entries[WindowKey(bundleID: bundleID, windowSize: window.size)]?.rect(in: window)
    }

    /// Record the box used for a capture. Capturing the full window forgets the entry.
    public mutating func record(box: CGRect, bundleID: String, window: CGRect) {
        let key = WindowKey(bundleID: bundleID, windowSize: window.size)
        if box.integral == window.integral {
            entries[key] = nil
        } else {
            entries[key] = SavedBox(box: box, window: window)
        }
    }

    public mutating func forgetAll() { entries.removeAll() }
}

public extension RegionMemory {
    func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(Array(entries).map { Entry(key: $0.key, box: $0.value) })
    }

    init(data: Data) throws {
        let list = try JSONDecoder().decode([Entry].self, from: data)
        self.init()
        for item in list { entries[item.key] = item.box }
    }

    private struct Entry: Codable {
        let key: WindowKey
        let box: SavedBox
    }
}

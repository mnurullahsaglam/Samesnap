import Foundation

/// User settings, stored in UserDefaults.
@MainActor
final class Preferences {
    static let shared = Preferences()
    private let defaults = UserDefaults.standard

    var pixelsFirst: Bool {
        get { defaults.bool(forKey: "pixelsFirst") }
        set { defaults.set(newValue, forKey: "pixelsFirst") }
    }

    var playSound: Bool {
        get { defaults.object(forKey: "playSound") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "playSound") }
    }
}

import Foundation

final class ClockPreferences {
    static let shared = ClockPreferences()

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let use24HourFormat = "monoclock.use24HourFormat"
        static let showSeconds = "monoclock.showSeconds"
        static let dimDisplay = "monoclock.dimDisplay"
        static let lastTimerDuration = "monoclock.lastTimerDuration"
        static let lastMode = "monoclock.lastMode"
    }

    private init() {
        defaults.register(defaults: [
            Keys.use24HourFormat: true,
            Keys.showSeconds: false,
            Keys.dimDisplay: false,
            Keys.lastTimerDuration: TimeInterval(300), // 5 minutes default
            Keys.lastMode: AppMode.clock.rawValue
        ])
    }

    var use24HourFormat: Bool {
        get { defaults.bool(forKey: Keys.use24HourFormat) }
        set { defaults.set(newValue, forKey: Keys.use24HourFormat) }
    }

    var showSeconds: Bool {
        get { defaults.bool(forKey: Keys.showSeconds) }
        set { defaults.set(newValue, forKey: Keys.showSeconds) }
    }

    var dimDisplay: Bool {
        get { defaults.bool(forKey: Keys.dimDisplay) }
        set { defaults.set(newValue, forKey: Keys.dimDisplay) }
    }

    var lastTimerDuration: TimeInterval {
        get {
            let stored = defaults.double(forKey: Keys.lastTimerDuration)
            return stored > 0 ? stored : 300
        }
        set {
            defaults.set(max(1, newValue), forKey: Keys.lastTimerDuration)
        }
    }

    var lastMode: AppMode {
        get { AppMode(rawValue: defaults.integer(forKey: Keys.lastMode)) ?? .clock }
        set { defaults.set(newValue.rawValue, forKey: Keys.lastMode) }
    }
}

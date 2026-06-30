import Foundation

class TimerPersistence {
    static let shared = TimerPersistence()

    private let userDefaults = UserDefaults.standard
    private let recentTimersKey = "recentTimers"
    private let lastDurationKey = "lastDuration"
    private let maxRecentTimers = 3

    /// The most recently set timer duration, restored on next launch.
    var lastDuration: TimeInterval {
        get {
            let v = userDefaults.double(forKey: lastDurationKey)
            return v > 0 ? v : 5 * 60
        }
        set { userDefaults.set(newValue, forKey: lastDurationKey) }
    }

    // Default timers: 5 min, 30 min, 1hr 30min
    private let defaultTimers: [TimeInterval] = [5 * 60, 30 * 60, 90 * 60]

    private init() {
        initializeDefaultTimers()
    }

    private func initializeDefaultTimers() {
        // If no recent timers exist, set defaults
        if getRecentTimers().isEmpty {
            userDefaults.set(defaultTimers, forKey: recentTimersKey)
        }
    }

    func getRecentTimers() -> [TimeInterval] {
        let timers = userDefaults.array(forKey: recentTimersKey) as? [TimeInterval] ?? []
        return timers.isEmpty ? defaultTimers : timers
    }

    func addRecentTimer(_ duration: TimeInterval) {
        var recents = getRecentTimers()

        // Remove if already exists (move to front)
        recents.removeAll { abs($0 - duration) < 0.1 }

        // Add to beginning
        recents.insert(duration, at: 0)

        // Keep only last 3
        if recents.count > maxRecentTimers {
            recents = Array(recents.prefix(maxRecentTimers))
        }

        userDefaults.set(recents, forKey: recentTimersKey)
    }

    func formatTime(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60
        let secs = Int(seconds) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        } else {
            return String(format: "%d:%02d", minutes, secs)
        }
    }
}

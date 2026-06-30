import Foundation
import Combine
import UserNotifications
import AppKit

enum TimerState {
    case idle
    case running
    case paused
    case completed
}

/// Ending-alarm intensity. Persisted as its rawValue under "alarmLevel".
enum AlarmLevel: String, CaseIterable, Identifiable {
    case small, medium, loud

    var id: String { rawValue }

    /// Short label for the segmented picker.
    var label: String {
        switch self {
        case .small:  return "Soft"
        case .medium: return "Med"
        case .loud:   return "Loud"
        }
    }

    /// System sound to ring.
    var soundName: String {
        switch self {
        case .small, .medium: return "Glass"
        case .loud:           return "Sosumi"
        }
    }

    /// How long to keep ringing. 0 == a single play.
    var duration: TimeInterval {
        switch self {
        case .small:  return 0
        case .medium: return 3.5
        case .loud:   return 6.0
        }
    }
}

/// Plays the ending alarm, looping for the chosen duration and stoppable
/// the moment the user interacts with the timer again.
@MainActor
final class AlarmPlayer {
    private var sound: NSSound?

    func fire(_ level: AlarmLevel) {
        stop()
        let s = NSSound(named: level.soundName) ?? NSSound(named: "Glass")
        s?.volume = 1.0
        if level.duration > 0 {
            s?.loops = true
            s?.play()
            sound = s
            DispatchQueue.main.asyncAfter(deadline: .now() + level.duration) { [weak self] in
                self?.stop()
            }
        } else {
            s?.loops = false
            s?.play()
            sound = s
        }
    }

    /// A single short play, used to audition a level when the user picks it.
    func preview(_ level: AlarmLevel) {
        stop()
        let s = NSSound(named: level.soundName) ?? NSSound(named: "Glass")
        s?.volume = 1.0
        s?.loops = false
        s?.play()
        sound = s
    }

    func stop() {
        sound?.stop()
        sound = nil
    }
}

@MainActor
class TimerManager: ObservableObject {
    @Published var state: TimerState = .idle
    @Published var remainingTime: TimeInterval = 5 * 60 // Default 5 minutes
    @Published var totalTime: TimeInterval = 5 * 60
    @Published var displayText: String = "5:00"

    private var timer: Timer?
    private let persistence: TimerPersistence
    private let alarmPlayer = AlarmPlayer()

    init(persistence: TimerPersistence = TimerPersistence.shared) {
        self.persistence = persistence
        // Restore the last-used timer duration.
        let last = persistence.lastDuration
        totalTime = last
        remainingTime = last
        updateDisplayText()
        requestNotificationPermission()
    }

    func setTime(_ seconds: TimeInterval) {
        guard state == .idle || state == .completed else { return }

        alarmPlayer.stop()
        totalTime = seconds
        remainingTime = seconds
        persistence.lastDuration = seconds
        updateDisplayText()
        state = .idle
    }

    /// Audition an alarm level from the UI.
    func previewAlarm(_ level: AlarmLevel) {
        alarmPlayer.preview(level)
    }

    func start() {
        guard state == .idle || state == .completed else { return }

        alarmPlayer.stop()
        state = .running
        startTimer()

        // Save to recent timers
        persistence.addRecentTimer(totalTime)
    }

    func pause() {
        guard state == .running else { return }

        state = .paused
        stopTimer()
    }

    func resume() {
        guard state == .paused else { return }

        state = .running
        startTimer()
    }

    func reset() {
        stopTimer()
        alarmPlayer.stop()
        remainingTime = totalTime
        state = .idle
        updateDisplayText()
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
        RunLoop.current.add(timer!, forMode: .common)
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func tick() {
        guard remainingTime > 0 else {
            complete()
            return
        }

        remainingTime -= 1
        updateDisplayText()
    }

    private func complete() {
        stopTimer()
        state = .completed
        // Keep remainingTime at totalTime to show original duration after completion
        remainingTime = totalTime
        updateDisplayText()

        // Send notification
        sendCompletionNotification()

        // Ring the ending alarm at the user's chosen intensity.
        let raw = UserDefaults.standard.string(forKey: "alarmLevel") ?? AlarmLevel.small.rawValue
        alarmPlayer.fire(AlarmLevel(rawValue: raw) ?? .small)
    }

    private func updateDisplayText() {
        let hours = Int(remainingTime) / 3600
        let minutes = (Int(remainingTime) % 3600) / 60
        let seconds = Int(remainingTime) % 60

        // Show minimal format: M:SS or H:MM:SS
        if hours > 0 {
            displayText = String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            displayText = String(format: "%d:%02d", minutes, seconds)
        }
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            if let error = error {
                print("Notification permission error: \(error)")
            }
            if granted {
                print("✅ Notification permission granted")
            } else {
                print("❌ Notification permission denied - Go to System Settings > Notifications > CountdownTimer")
            }
        }
    }

    private func sendCompletionNotification() {
        let content = UNMutableNotificationContent()
        content.title = "⏰ Time's Up!"
        content.body = "Timer finished"
        content.sound = .default
        content.interruptionLevel = .timeSensitive // Make it show even in Do Not Disturb

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil // Deliver immediately
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Notification error: \(error)")
            } else {
                print("✅ Notification sent successfully")
            }
        }
    }

}

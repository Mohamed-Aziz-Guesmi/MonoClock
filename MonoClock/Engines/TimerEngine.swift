import Foundation
import UserNotifications

final class TimerEngine {
    enum State {
        case idle
        case running
        case paused
        case finished
    }

    private(set) var state: State = .idle
    private(set) var totalDuration: TimeInterval
    private var pausedRemaining: TimeInterval
    private var endDate: Date?

    private let notificationIdentifier = "com.monoclock.timer.finished"

    var onFinish: (() -> Void)?

    init(initialDuration: TimeInterval) {
        let clamped = max(1, initialDuration)
        self.totalDuration = clamped
        self.pausedRemaining = clamped
    }

    var remainingTime: TimeInterval {
        switch state {
        case .idle:
            return totalDuration
        case .paused:
            return pausedRemaining
        case .finished:
            return 0
        case .running:
            guard let endDate = endDate else { return 0 }
            return max(0, endDate.timeIntervalSinceNow)
        }
    }

    var isRunning: Bool {
        return state == .running
    }

    var isFinished: Bool {
        return state == .finished
    }

    func setDuration(_ duration: TimeInterval) {
        let clamped = max(1, duration)
        totalDuration = clamped
        pausedRemaining = clamped
        endDate = nil
        state = .idle
        cancelScheduledNotification()
    }

    func start() {
        switch state {
        case .running:
            return
        case .finished:
            pausedRemaining = totalDuration
            endDate = Date().addingTimeInterval(totalDuration)
            state = .running
        case .idle:
            endDate = Date().addingTimeInterval(totalDuration)
            state = .running
        case .paused:
            let remaining = max(0.05, pausedRemaining)
            endDate = Date().addingTimeInterval(remaining)
            state = .running
        }
        scheduleFinishNotification(after: remainingTime)
    }

    func pause() {
        guard state == .running else { return }
        pausedRemaining = remainingTime
        endDate = nil
        state = .paused
        cancelScheduledNotification()
    }

    func reset() {
        pausedRemaining = totalDuration
        endDate = nil
        state = .idle
        cancelScheduledNotification()
    }

    func acknowledgeFinish() {
        guard state == .finished else { return }
        reset()
    }

    /// Call on each tick (and when returning to foreground) to detect timer completion.
    func update() {
        guard state == .running, let endDate = endDate else { return }
        if Date() >= endDate {
            self.endDate = nil
            self.pausedRemaining = 0
            self.state = .finished
            cancelScheduledNotification()
            onFinish?()
        }
    }

    // MARK: - Background Notification (iOS 10+ / iOS 12 compatible)

    func requestNotificationPermissionIfNeeded() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    private func scheduleFinishNotification(after seconds: TimeInterval) {
        cancelScheduledNotification()
        guard seconds >= 1 else { return }

        let content = UNMutableNotificationContent()
        content.title = "Timer Complete"
        content.body = "Your MonoClock countdown has finished."
        content.sound = UNNotificationSound.default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        let request = UNNotificationRequest(
            identifier: notificationIdentifier,
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }

    private func cancelScheduledNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [notificationIdentifier]
        )
    }
}

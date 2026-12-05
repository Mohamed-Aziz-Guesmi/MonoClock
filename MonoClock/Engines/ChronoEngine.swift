import Foundation

struct ChronoLap {
    let index: Int
    let splitTime: TimeInterval
    let totalTime: TimeInterval
}

final class ChronoEngine {
    private(set) var isRunning: Bool = false
    private(set) var laps: [ChronoLap] = []

    private var accumulatedTime: TimeInterval = 0
    private var startDate: Date?
    private var lastLapTotalTime: TimeInterval = 0

    var elapsedTime: TimeInterval {
        if isRunning, let startDate = startDate {
            return accumulatedTime + max(0, Date().timeIntervalSince(startDate))
        }
        return accumulatedTime
    }

    var hasStarted: Bool {
        return isRunning || accumulatedTime > 0
    }

    func start() {
        guard !isRunning else { return }
        startDate = Date()
        isRunning = true
    }

    func pause() {
        guard isRunning else { return }
        accumulatedTime = elapsedTime
        startDate = nil
        isRunning = false
    }

    func toggle() {
        if isRunning {
            pause()
        } else {
            start()
        }
    }

    @discardableResult
    func recordLap() -> ChronoLap? {
        guard isRunning else { return nil }
        let total = elapsedTime
        let split = max(0, total - lastLapTotalTime)
        lastLapTotalTime = total
        let lap = ChronoLap(index: laps.count + 1, splitTime: split, totalTime: total)
        laps.append(lap)
        return lap
    }

    func reset() {
        isRunning = false
        accumulatedTime = 0
        startDate = nil
        lastLapTotalTime = 0
        laps.removeAll()
    }
}

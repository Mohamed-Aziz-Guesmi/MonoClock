import Foundation

struct ClockParts {
    let hours: String
    let minutes: String
    let seconds: String
    let period: String? // "AM" / "PM" when 12h mode is enabled
}

enum TimeFormatter {
    static func clockParts(from date: Date, use24Hour: Bool) -> ClockParts {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.hour, .minute, .second], from: date)
        let rawHour = components.hour ?? 0
        let minute = components.minute ?? 0
        let second = components.second ?? 0

        let displayHour: Int
        let period: String?

        if use24Hour {
            displayHour = rawHour
            period = nil
        } else {
            period = rawHour < 12 ? "AM" : "PM"
            let mod = rawHour % 12
            displayHour = mod == 0 ? 12 : mod
        }

        let hourString = use24Hour
            ? String(format: "%02d", displayHour)
            : String(format: "%d", displayHour)

        return ClockParts(
            hours: hourString,
            minutes: String(format: "%02d", minute),
            seconds: String(format: "%02d", second),
            period: period
        )
    }

    static func formattedClockLine(from date: Date, use24Hour: Bool, showSeconds: Bool) -> (main: String, suffix: String?) {
        let parts = clockParts(from: date, use24Hour: use24Hour)
        let main = showSeconds
            ? "\(parts.hours):\(parts.minutes):\(parts.seconds)"
            : "\(parts.hours):\(parts.minutes)"
        return (main, parts.period)
    }

    static func formattedTimer(remaining: TimeInterval) -> String {
        let clamped = max(0, remaining)
        // Use ceil while actively counting down so 00:01 holds for a full second until 00:00
        let totalSeconds = Int(ceil(clamped - 0.0001))
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }

    static func formattedChrono(elapsed: TimeInterval) -> String {
        let clamped = max(0, elapsed)
        let totalCentiseconds = Int(floor(clamped * 100.0))
        let centiseconds = totalCentiseconds % 100
        let totalSeconds = totalCentiseconds / 100
        let seconds = totalSeconds % 60
        let minutes = (totalSeconds / 60) % 60
        let hours = totalSeconds / 3600

        if hours > 0 {
            return String(format: "%d:%02d:%02d.%02d", hours, minutes, seconds, centiseconds)
        } else {
            return String(format: "%02d:%02d.%02d", minutes, seconds, centiseconds)
        }
    }
}

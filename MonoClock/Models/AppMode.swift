import Foundation

enum AppMode: Int, CaseIterable {
    case clock = 0
    case timer = 1
    case chrono = 2

    var title: String {
        switch self {
        case .clock: return "CLOCK"
        case .timer: return "TIMER"
        case .chrono: return "CHRONO"
        }
    }
}

import Foundation

enum StatusItemOrder: String, Codable, CaseIterable, Equatable {
    case stopwatchLeft
    case pomodoroLeft

    var title: String {
        switch self {
        case .stopwatchLeft:
            return "Stopwatch Left"
        case .pomodoroLeft:
            return "Pomodoro Left"
        }
    }
}

struct AppSettings: Codable, Equatable {
    static let `default` = AppSettings(
        pomodoroMinutes: 25,
        notificationsEnabled: true,
        itemOrder: .stopwatchLeft
    )
    static let presetMinutes = [15, 20, 25, 30, 45, 60]

    var pomodoroMinutes: Int
    var notificationsEnabled: Bool
    var itemOrder: StatusItemOrder

    var statusItemCreationOrder: [StatusItemKind] {
        switch itemOrder {
        case .stopwatchLeft:
            return [.pomodoro, .stopwatch]
        case .pomodoroLeft:
            return [.stopwatch, .pomodoro]
        }
    }
}

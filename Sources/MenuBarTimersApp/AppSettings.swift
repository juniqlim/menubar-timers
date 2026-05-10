import Foundation
import CoreGraphics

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

enum SegmentSpacing: String, Codable, CaseIterable, Equatable {
    case compact
    case regular
    case loose

    var title: String {
        switch self {
        case .compact:
            return "Compact"
        case .regular:
            return "Regular"
        case .loose:
            return "Loose"
        }
    }

    var points: CGFloat {
        switch self {
        case .compact:
            return 2
        case .regular:
            return 6
        case .loose:
            return 12
        }
    }
}

enum VisibleItems: String, Codable, CaseIterable, Equatable {
    case both
    case stopwatchOnly
    case pomodoroOnly

    var title: String {
        switch self {
        case .both:
            return "Both"
        case .stopwatchOnly:
            return "Stopwatch Only"
        case .pomodoroOnly:
            return "Pomodoro Only"
        }
    }
}

struct AppSettings: Codable, Equatable {
    static let `default` = AppSettings(
        pomodoroMinutes: 25,
        notificationsEnabled: true,
        itemOrder: .stopwatchLeft,
        segmentSpacing: .compact,
        visibleItems: .both
    )
    static let presetMinutes = [15, 20, 25, 30, 45, 60]

    var pomodoroMinutes: Int
    var notificationsEnabled: Bool
    var itemOrder: StatusItemOrder
    var segmentSpacing: SegmentSpacing
    var visibleItems: VisibleItems

    var statusItemCreationOrder: [StatusItemKind] {
        switch itemOrder {
        case .stopwatchLeft:
            return [.stopwatch, .pomodoro]
        case .pomodoroLeft:
            return [.pomodoro, .stopwatch]
        }
    }
}

import Foundation

public struct PomodoroTimer: Sendable, Equatable {
    public let duration: TimeInterval
    private var remainingSecondsWhenPaused: TimeInterval
    private var startedAt: Date?

    public init(duration: TimeInterval, remainingSecondsWhenPaused: TimeInterval? = nil, startedAt: Date? = nil) {
        self.duration = duration
        self.remainingSecondsWhenPaused = remainingSecondsWhenPaused ?? duration
        self.startedAt = startedAt
    }

    public var isRunning: Bool {
        startedAt != nil
    }

    public mutating func start(now: Date = .now) {
        guard startedAt == nil, remainingSecondsWhenPaused > 0 else { return }
        startedAt = now
    }

    public mutating func pause(now: Date = .now) {
        guard startedAt != nil else { return }
        remainingSecondsWhenPaused = remaining(at: now)
        startedAt = nil
    }

    public mutating func reset() {
        remainingSecondsWhenPaused = duration
        startedAt = nil
    }

    public func remaining(at now: Date = .now) -> TimeInterval {
        guard let startedAt else {
            return max(0, remainingSecondsWhenPaused)
        }

        let elapsed = max(0, now.timeIntervalSince(startedAt))
        return max(0, remainingSecondsWhenPaused - elapsed)
    }

    public func isCompleted(at now: Date = .now) -> Bool {
        remaining(at: now) <= 0
    }
}

import Foundation

public struct StopwatchTimer: Sendable, Equatable {
    private var accumulatedSeconds: TimeInterval
    private var startedAt: Date?

    public init(accumulatedSeconds: TimeInterval = 0, startedAt: Date? = nil) {
        self.accumulatedSeconds = accumulatedSeconds
        self.startedAt = startedAt
    }

    public var isRunning: Bool {
        startedAt != nil
    }

    public mutating func start(now: Date = .now) {
        guard startedAt == nil else { return }
        startedAt = now
    }

    public mutating func pause(now: Date = .now) {
        guard let startedAt else { return }
        accumulatedSeconds += max(0, now.timeIntervalSince(startedAt))
        self.startedAt = nil
    }

    public mutating func reset() {
        accumulatedSeconds = 0
        startedAt = nil
    }

    public func elapsed(at now: Date = .now) -> TimeInterval {
        guard let startedAt else {
            return accumulatedSeconds
        }

        return accumulatedSeconds + max(0, now.timeIntervalSince(startedAt))
    }
}

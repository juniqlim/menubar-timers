import Foundation
import XCTest
@testable import TimersCore

final class PomodoroTimerTests: XCTestCase {
    func test_pomodoroCountsDownBasedOnWallClockTime() {
        let start = Date(timeIntervalSinceReferenceDate: 2_000)
        var timer = PomodoroTimer(duration: 25 * 60)

        timer.start(now: start)

        XCTAssertEqual(timer.remaining(at: start.addingTimeInterval(30)), 25 * 60 - 30)
        XCTAssertFalse(timer.isCompleted(at: start.addingTimeInterval(30)))
    }

    func test_pomodoroPauseFreezesRemainingTimeUntilResume() {
        let start = Date(timeIntervalSinceReferenceDate: 2_000)
        var timer = PomodoroTimer(duration: 10 * 60)

        timer.start(now: start)
        timer.pause(now: start.addingTimeInterval(120))

        XCTAssertEqual(timer.remaining(at: start.addingTimeInterval(300)), 8 * 60)
        XCTAssertFalse(timer.isRunning)

        timer.start(now: start.addingTimeInterval(300))
        XCTAssertEqual(timer.remaining(at: start.addingTimeInterval(360)), 7 * 60)
    }

    func test_pomodoroCompletesAtZeroAndNeverGoesNegative() {
        let start = Date(timeIntervalSinceReferenceDate: 2_000)
        var timer = PomodoroTimer(duration: 5)

        timer.start(now: start)

        XCTAssertEqual(timer.remaining(at: start.addingTimeInterval(5)), 0)
        XCTAssertEqual(timer.remaining(at: start.addingTimeInterval(30)), 0)
        XCTAssertTrue(timer.isCompleted(at: start.addingTimeInterval(5)))
    }

    func test_pomodoroResetRestoresOriginalDuration() {
        let start = Date(timeIntervalSinceReferenceDate: 2_000)
        var timer = PomodoroTimer(duration: 15 * 60)

        timer.start(now: start)
        timer.pause(now: start.addingTimeInterval(60))
        timer.reset()

        XCTAssertEqual(timer.remaining(at: start.addingTimeInterval(120)), 15 * 60)
        XCTAssertFalse(timer.isRunning)
    }
}

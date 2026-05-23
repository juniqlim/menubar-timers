import Foundation
import XCTest
@testable import TimersCore

final class StopwatchTimerTests: XCTestCase {
    func test_stopwatchAccumulatesElapsedAcrossPauseAndResume() {
        let start = Date(timeIntervalSinceReferenceDate: 1_000)
        var timer = StopwatchTimer()

        timer.start(now: start)
        XCTAssertTrue(timer.isRunning)
        XCTAssertEqual(timer.elapsed(at: start.addingTimeInterval(5)), 5)

        timer.pause(now: start.addingTimeInterval(5))
        XCTAssertFalse(timer.isRunning)
        XCTAssertEqual(timer.elapsed(at: start.addingTimeInterval(20)), 5)

        timer.start(now: start.addingTimeInterval(20))
        XCTAssertEqual(timer.elapsed(at: start.addingTimeInterval(27)), 12)
    }

    func test_stopwatchResetClearsState() {
        let start = Date(timeIntervalSinceReferenceDate: 1_000)
        var timer = StopwatchTimer()

        timer.start(now: start)
        timer.pause(now: start.addingTimeInterval(8))
        timer.reset()

        XCTAssertEqual(timer.elapsed(at: start.addingTimeInterval(30)), 0)
        XCTAssertFalse(timer.isRunning)
    }
}

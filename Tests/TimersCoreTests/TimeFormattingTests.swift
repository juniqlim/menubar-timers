import XCTest
@testable import TimersCore

final class TimeFormattingTests: XCTestCase {
    func test_elapsedFormattingUsesMinuteSecondBelowOneHour() {
        XCTAssertEqual(TimeFormatter.formatElapsed(seconds: 65), "01:05")
    }

    func test_elapsedFormattingUsesHourMinuteSecondAtOneHourOrMore() {
        XCTAssertEqual(TimeFormatter.formatElapsed(seconds: 3_726), "01:02:06")
    }

    func test_remainingFormattingRoundsUpPartialSeconds() {
        XCTAssertEqual(TimeFormatter.formatRemaining(seconds: 125.1), "02:06")
    }

    func test_remainingFormattingClampsNegativeValuesToZero() {
        XCTAssertEqual(TimeFormatter.formatRemaining(seconds: -1), "00:00")
    }
}

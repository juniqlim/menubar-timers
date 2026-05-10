import Testing
@testable import TimersCore

@Test
func elapsedFormattingUsesMinuteSecondBelowOneHour() {
    #expect(TimeFormatter.formatElapsed(seconds: 65) == "01:05")
}

@Test
func elapsedFormattingUsesHourMinuteSecondAtOneHourOrMore() {
    #expect(TimeFormatter.formatElapsed(seconds: 3_726) == "01:02:06")
}

@Test
func remainingFormattingRoundsUpPartialSeconds() {
    #expect(TimeFormatter.formatRemaining(seconds: 125.1) == "02:06")
}

@Test
func remainingFormattingClampsNegativeValuesToZero() {
    #expect(TimeFormatter.formatRemaining(seconds: -1) == "00:00")
}

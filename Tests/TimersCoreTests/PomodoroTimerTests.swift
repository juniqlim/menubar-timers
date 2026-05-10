import Foundation
import Testing
@testable import TimersCore

@Test
func pomodoroCountsDownBasedOnWallClockTime() {
    let start = Date(timeIntervalSinceReferenceDate: 2_000)
    var timer = PomodoroTimer(duration: 25 * 60)

    timer.start(now: start)

    #expect(timer.remaining(at: start.addingTimeInterval(30)) == 25 * 60 - 30)
    #expect(!timer.isCompleted(at: start.addingTimeInterval(30)))
}

@Test
func pomodoroPauseFreezesRemainingTimeUntilResume() {
    let start = Date(timeIntervalSinceReferenceDate: 2_000)
    var timer = PomodoroTimer(duration: 10 * 60)

    timer.start(now: start)
    timer.pause(now: start.addingTimeInterval(120))

    #expect(timer.remaining(at: start.addingTimeInterval(300)) == 8 * 60)
    #expect(!timer.isRunning)

    timer.start(now: start.addingTimeInterval(300))
    #expect(timer.remaining(at: start.addingTimeInterval(360)) == 7 * 60)
}

@Test
func pomodoroCompletesAtZeroAndNeverGoesNegative() {
    let start = Date(timeIntervalSinceReferenceDate: 2_000)
    var timer = PomodoroTimer(duration: 5)

    timer.start(now: start)

    #expect(timer.remaining(at: start.addingTimeInterval(5)) == 0)
    #expect(timer.remaining(at: start.addingTimeInterval(30)) == 0)
    #expect(timer.isCompleted(at: start.addingTimeInterval(5)))
}

@Test
func pomodoroResetRestoresOriginalDuration() {
    let start = Date(timeIntervalSinceReferenceDate: 2_000)
    var timer = PomodoroTimer(duration: 15 * 60)

    timer.start(now: start)
    timer.pause(now: start.addingTimeInterval(60))
    timer.reset()

    #expect(timer.remaining(at: start.addingTimeInterval(120)) == 15 * 60)
    #expect(!timer.isRunning)
}

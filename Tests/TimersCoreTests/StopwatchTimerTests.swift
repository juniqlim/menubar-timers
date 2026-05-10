import Foundation
import Testing
@testable import TimersCore

@Test
func stopwatchAccumulatesElapsedAcrossPauseAndResume() {
    let start = Date(timeIntervalSinceReferenceDate: 1_000)
    var timer = StopwatchTimer()

    timer.start(now: start)
    #expect(timer.isRunning)
    #expect(timer.elapsed(at: start.addingTimeInterval(5)) == 5)

    timer.pause(now: start.addingTimeInterval(5))
    #expect(!timer.isRunning)
    #expect(timer.elapsed(at: start.addingTimeInterval(20)) == 5)

    timer.start(now: start.addingTimeInterval(20))
    #expect(timer.elapsed(at: start.addingTimeInterval(27)) == 12)
}

@Test
func stopwatchResetClearsState() {
    let start = Date(timeIntervalSinceReferenceDate: 1_000)
    var timer = StopwatchTimer()

    timer.start(now: start)
    timer.pause(now: start.addingTimeInterval(8))
    timer.reset()

    #expect(timer.elapsed(at: start.addingTimeInterval(30)) == 0)
    #expect(!timer.isRunning)
}

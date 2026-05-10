import AppKit
import Testing
@testable import MenuBarTimersApp

@Test
func settingsWindowUsesStableIdentifier() {
    #expect(settingsWindowTitle == "Settings")
    #expect(settingsWindowFrame.width == 320)
}

@Test
func statusItemUsesOwnedMenuPresentation() {
    #expect(statusItemMenuPresentationStyle == .ownedByStatusItem)
}

@Test
func defaultVisualOrderPlacesStopwatchOnTheLeft() {
    #expect(AppSettings.default.statusItemCreationOrder == [.pomodoro, .stopwatch])
}

@Test
func settingsCanSwitchVisualOrderToPomodoroOnTheLeft() {
    let settings = AppSettings(
        pomodoroMinutes: 25,
        notificationsEnabled: true,
        itemOrder: .pomodoroLeft
    )

    #expect(settings.statusItemCreationOrder == [.stopwatch, .pomodoro])
}

@Test
func shortSecondaryPressShowsMenu() {
    #expect(SecondaryPressOutcome.from(pressDuration: 0.2) == .showMenu)
}

@Test
func longSecondaryPressResets() {
    #expect(SecondaryPressOutcome.from(pressDuration: 0.7) == .reset)
}

@Test
func leftMouseUpMapsToPrimaryAction() {
    #expect(StatusItemClickKind.from(eventType: .leftMouseUp, modifierFlags: []) == .primary)
}

@Test
func rightMouseUpMapsToSecondaryAction() {
    #expect(StatusItemClickKind.from(eventType: .rightMouseUp, modifierFlags: []) == .secondary)
}

@Test
func controlLeftClickMapsToSecondaryAction() {
    #expect(StatusItemClickKind.from(eventType: .leftMouseUp, modifierFlags: [.control]) == .secondary)
}

@Test
func unrelatedEventsAreIgnored() {
    #expect(StatusItemClickKind.from(eventType: .leftMouseDown, modifierFlags: []) == nil)
}

@Test
func stopwatchTitleUsesEmojiPrefix() {
    #expect(StatusItemTitle.stopwatch(timeText: "01:23") == "⏱ 01:23")
}

@Test
func pomodoroTitleUsesTomatoPrefix() {
    #expect(StatusItemTitle.pomodoro(timeText: "24:59") == "🍅 24:59")
}

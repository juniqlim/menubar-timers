import AppKit
import Testing
@testable import MenuBarTimersApp

@Test
func secondaryPanelUsesMenuPresentation() {
    #expect(secondaryPanelPresentationStyle == .menu)
}

@Test
func settingsMenuContainsExpectedSections() {
    #expect(settingsMenuSections == [.reset, .order, .pomodoro, .spacing, .visible, .notifications, .quit])
}

@Test
func statusItemUsesOwnedMenuPresentation() {
    #expect(statusItemPresentationStyle == .singleCombinedItem)
}

@Test
func defaultGapStyleUsesCompactSpacing() {
    #expect(AppSettings.default.segmentSpacing == .compact)
}

@Test
func defaultVisibilityShowsBothTimers() {
    #expect(AppSettings.default.visibleItems == .both)
}

@Test
func stopwatchOnlyVisibilityShowsSingleStopwatchSegment() {
    let settings = AppSettings(
        pomodoroMinutes: 25,
        notificationsEnabled: true,
        itemOrder: .stopwatchLeft,
        segmentSpacing: .compact,
        visibleItems: .stopwatchOnly
    )

    let segments = CombinedStatusSegments.make(
        order: settings.statusItemCreationOrder,
        visibility: settings.visibleItems,
        stopwatchText: "⏱ 00:01",
        pomodoroText: "🍅 25:00"
    )

    #expect(segments.map(\.kind) == [.stopwatch])
}

@Test
func pomodoroOnlyVisibilityShowsSinglePomodoroSegment() {
    let settings = AppSettings(
        pomodoroMinutes: 25,
        notificationsEnabled: true,
        itemOrder: .stopwatchLeft,
        segmentSpacing: .compact,
        visibleItems: .pomodoroOnly
    )

    let segments = CombinedStatusSegments.make(
        order: settings.statusItemCreationOrder,
        visibility: settings.visibleItems,
        stopwatchText: "⏱ 00:01",
        pomodoroText: "🍅 25:00"
    )

    #expect(segments.map(\.kind) == [.pomodoro])
}

@Test
func looseGapStyleUsesWiderSpacing() {
    let settings = AppSettings(
        pomodoroMinutes: 25,
        notificationsEnabled: true,
        itemOrder: .stopwatchLeft,
        segmentSpacing: .loose,
        visibleItems: .both
    )

    #expect(settings.segmentSpacing.points > SegmentSpacing.compact.points)
}

@Test
func defaultVisualOrderPlacesStopwatchOnTheLeft() {
    #expect(AppSettings.default.statusItemCreationOrder == [.stopwatch, .pomodoro])
}

@Test
func settingsCanSwitchVisualOrderToPomodoroOnTheLeft() {
    let settings = AppSettings(
        pomodoroMinutes: 25,
        notificationsEnabled: true,
        itemOrder: .pomodoroLeft,
        segmentSpacing: .compact,
        visibleItems: .both
    )

    #expect(settings.statusItemCreationOrder == [.pomodoro, .stopwatch])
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

@Test
func combinedSegmentsRespectConfiguredOrder() {
    let segments = CombinedStatusSegments.make(
        order: [.pomodoro, .stopwatch],
        visibility: .both,
        stopwatchText: "⏱ 00:01",
        pomodoroText: "🍅 25:00"
    )

    #expect(segments.map(\.kind) == [.pomodoro, .stopwatch])
}

@Test
func combinedLayoutUsesTightGapBetweenSegments() {
    let layout = CombinedStatusItemLayout(
        segments: [
            .init(kind: .stopwatch, text: "⏱ 00:01"),
            .init(kind: .pomodoro, text: "🍅 25:00"),
        ],
        segmentWidths: [56, 60],
        gapWidth: SegmentSpacing.compact.points
    )

    #expect(layout.totalWidth == 56 + SegmentSpacing.compact.points + 60)
}

@Test
func hitTestingResolvesLeftAndRightSegments() {
    let layout = CombinedStatusItemLayout(
        segments: [
            .init(kind: .stopwatch, text: "⏱ 00:01"),
            .init(kind: .pomodoro, text: "🍅 25:00"),
        ],
        segmentWidths: [56, 60],
        gapWidth: SegmentSpacing.compact.points
    )

    #expect(layout.segment(atX: 10, contentOriginX: 0)?.kind == .stopwatch)
    #expect(layout.segment(atX: 80, contentOriginX: 0)?.kind == .pomodoro)
}

@Test
func hitTestingAccountsForCenteredContentOrigin() {
    let layout = CombinedStatusItemLayout(
        segments: [
            .init(kind: .stopwatch, text: "⏱ 00:01"),
            .init(kind: .pomodoro, text: "🍅 25:00"),
        ],
        segmentWidths: [56, 60],
        gapWidth: 2
    )

    #expect(layout.segment(atX: 20, contentOriginX: 12)?.kind == .stopwatch)
    #expect(layout.segment(atX: 90, contentOriginX: 12)?.kind == .pomodoro)
}

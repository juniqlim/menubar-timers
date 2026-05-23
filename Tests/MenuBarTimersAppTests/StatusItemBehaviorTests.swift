import AppKit
import XCTest
@testable import MenuBarTimersApp

final class StatusItemBehaviorTests: XCTestCase {
    func test_secondaryPanelUsesMenuPresentation() {
        XCTAssertEqual(secondaryPanelPresentationStyle, .menu)
    }

    func test_settingsMenuContainsExpectedSections() {
        XCTAssertEqual(settingsMenuSections, [.reset, .order, .pomodoro, .spacing, .visible, .notifications, .quit])
    }

    func test_statusItemUsesOwnedMenuPresentation() {
        XCTAssertEqual(statusItemPresentationStyle, .singleCombinedItem)
    }

    func test_defaultGapStyleUsesCompactSpacing() {
        XCTAssertEqual(AppSettings.default.segmentSpacing, .compact)
    }

    func test_defaultVisibilityShowsBothTimers() {
        XCTAssertEqual(AppSettings.default.visibleItems, .both)
    }

    func test_stopwatchOnlyVisibilityShowsSingleStopwatchSegment() {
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

        XCTAssertEqual(segments.map(\.kind), [.stopwatch])
    }

    func test_pomodoroOnlyVisibilityShowsSinglePomodoroSegment() {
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

        XCTAssertEqual(segments.map(\.kind), [.pomodoro])
    }

    func test_looseGapStyleUsesWiderSpacing() {
        let settings = AppSettings(
            pomodoroMinutes: 25,
            notificationsEnabled: true,
            itemOrder: .stopwatchLeft,
            segmentSpacing: .loose,
            visibleItems: .both
        )

        XCTAssertGreaterThan(settings.segmentSpacing.points, SegmentSpacing.compact.points)
    }

    func test_defaultVisualOrderPlacesStopwatchOnTheLeft() {
        XCTAssertEqual(AppSettings.default.statusItemCreationOrder, [.stopwatch, .pomodoro])
    }

    func test_settingsCanSwitchVisualOrderToPomodoroOnTheLeft() {
        let settings = AppSettings(
            pomodoroMinutes: 25,
            notificationsEnabled: true,
            itemOrder: .pomodoroLeft,
            segmentSpacing: .compact,
            visibleItems: .both
        )

        XCTAssertEqual(settings.statusItemCreationOrder, [.pomodoro, .stopwatch])
    }

    func test_shortSecondaryPressShowsMenu() {
        XCTAssertEqual(SecondaryPressOutcome.from(pressDuration: 0.2), .showMenu)
    }

    func test_longSecondaryPressResets() {
        XCTAssertEqual(SecondaryPressOutcome.from(pressDuration: 0.7), .reset)
    }

    func test_leftMouseUpMapsToPrimaryAction() {
        XCTAssertEqual(StatusItemClickKind.from(eventType: .leftMouseUp, modifierFlags: []), .primary)
    }

    func test_rightMouseUpMapsToSecondaryAction() {
        XCTAssertEqual(StatusItemClickKind.from(eventType: .rightMouseUp, modifierFlags: []), .secondary)
    }

    func test_controlLeftClickMapsToSecondaryAction() {
        XCTAssertEqual(StatusItemClickKind.from(eventType: .leftMouseUp, modifierFlags: [.control]), .secondary)
    }

    func test_unrelatedEventsAreIgnored() {
        XCTAssertNil(StatusItemClickKind.from(eventType: .leftMouseDown, modifierFlags: []))
    }

    func test_stopwatchTitleUsesEmojiPrefix() {
        XCTAssertEqual(StatusItemTitle.stopwatch(timeText: "01:23"), "⏱ 01:23")
    }

    func test_pomodoroTitleUsesTomatoPrefix() {
        XCTAssertEqual(StatusItemTitle.pomodoro(timeText: "24:59"), "🍅 24:59")
    }

    func test_combinedSegmentsRespectConfiguredOrder() {
        let segments = CombinedStatusSegments.make(
            order: [.pomodoro, .stopwatch],
            visibility: .both,
            stopwatchText: "⏱ 00:01",
            pomodoroText: "🍅 25:00"
        )

        XCTAssertEqual(segments.map(\.kind), [.pomodoro, .stopwatch])
    }

    func test_combinedLayoutUsesTightGapBetweenSegments() {
        let layout = CombinedStatusItemLayout(
            segments: [
                .init(kind: .stopwatch, text: "⏱ 00:01"),
                .init(kind: .pomodoro, text: "🍅 25:00"),
            ],
            segmentWidths: [56, 60],
            gapWidth: SegmentSpacing.compact.points
        )

        XCTAssertEqual(layout.totalWidth, 56 + SegmentSpacing.compact.points + 60)
    }

    func test_hitTestingResolvesLeftAndRightSegments() {
        let layout = CombinedStatusItemLayout(
            segments: [
                .init(kind: .stopwatch, text: "⏱ 00:01"),
                .init(kind: .pomodoro, text: "🍅 25:00"),
            ],
            segmentWidths: [56, 60],
            gapWidth: SegmentSpacing.compact.points
        )

        XCTAssertEqual(layout.segment(atX: 10, contentOriginX: 0)?.kind, .stopwatch)
        XCTAssertEqual(layout.segment(atX: 80, contentOriginX: 0)?.kind, .pomodoro)
    }

    func test_hitTestingAccountsForCenteredContentOrigin() {
        let layout = CombinedStatusItemLayout(
            segments: [
                .init(kind: .stopwatch, text: "⏱ 00:01"),
                .init(kind: .pomodoro, text: "🍅 25:00"),
            ],
            segmentWidths: [56, 60],
            gapWidth: 2
        )

        XCTAssertEqual(layout.segment(atX: 20, contentOriginX: 12)?.kind, .stopwatch)
        XCTAssertEqual(layout.segment(atX: 90, contentOriginX: 12)?.kind, .pomodoro)
    }
}

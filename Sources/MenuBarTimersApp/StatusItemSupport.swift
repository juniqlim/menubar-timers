import AppKit

enum StatusItemKind: Equatable {
    case stopwatch
    case pomodoro
}

enum StatusItemPresentationStyle: Equatable {
    case singleCombinedItem
}

let statusItemPresentationStyle: StatusItemPresentationStyle = .singleCombinedItem

enum SecondaryPanelPresentationStyle: Equatable {
    case menu
}

let secondaryPanelPresentationStyle: SecondaryPanelPresentationStyle = .menu

enum SettingsMenuSection: Equatable {
    case reset
    case order
    case pomodoro
    case spacing
    case visible
    case notifications
    case quit
}

let settingsMenuSections: [SettingsMenuSection] = [.reset, .order, .pomodoro, .spacing, .visible, .notifications, .quit]

enum StatusItemClickKind: Equatable {
    case primary
    case secondary

    static func from(
        eventType: NSEvent.EventType,
        modifierFlags: NSEvent.ModifierFlags
    ) -> StatusItemClickKind? {
        switch eventType {
        case .rightMouseUp:
            return .secondary
        case .leftMouseUp:
            return modifierFlags.contains(.control) ? .secondary : .primary
        default:
            return nil
        }
    }
}

enum SecondaryPressOutcome: Equatable {
    case showMenu
    case reset

    static let longPressThreshold: TimeInterval = 0.5

    static func from(pressDuration: TimeInterval) -> SecondaryPressOutcome {
        pressDuration >= longPressThreshold ? .reset : .showMenu
    }
}

enum StatusItemTitle {
    static func stopwatch(timeText: String) -> String {
        "⏱ \(timeText)"
    }

    static func pomodoro(timeText: String) -> String {
        "🍅 \(timeText)"
    }
}

struct CombinedStatusSegment: Equatable {
    let kind: StatusItemKind
    let text: String
}

enum CombinedStatusSegments {
    static func make(
        order: [StatusItemKind],
        visibility: VisibleItems,
        stopwatchText: String,
        pomodoroText: String
    ) -> [CombinedStatusSegment] {
        order.compactMap { kind in
            switch (visibility, kind) {
            case (.stopwatchOnly, .pomodoro):
                return nil
            case (.pomodoroOnly, .stopwatch):
                return nil
            case (_, .stopwatch):
                return CombinedStatusSegment(kind: .stopwatch, text: stopwatchText)
            case (_, .pomodoro):
                return CombinedStatusSegment(kind: .pomodoro, text: pomodoroText)
            }
        }
    }
}

struct CombinedStatusItemLayout: Equatable {
    let segments: [CombinedStatusSegment]
    let segmentWidths: [CGFloat]
    let gapWidth: CGFloat

    var totalWidth: CGFloat {
        guard !segmentWidths.isEmpty else { return 0 }
        return segmentWidths.reduce(0, +) + gapWidth * CGFloat(segmentWidths.count - 1)
    }

    func segment(atX x: CGFloat, contentOriginX: CGFloat) -> CombinedStatusSegment? {
        guard segments.count == segmentWidths.count else { return nil }

        var cursor: CGFloat = contentOriginX
        for (index, segment) in segments.enumerated() {
            let width = segmentWidths[index]
            if x >= cursor, x <= cursor + width {
                return segment
            }
            cursor += width + gapWidth
        }
        return nil
    }

    func rect(for kind: StatusItemKind, height: CGFloat) -> NSRect? {
        guard segments.count == segmentWidths.count else { return nil }

        var cursor: CGFloat = 0
        for (index, segment) in segments.enumerated() {
            let width = segmentWidths[index]
            if segment.kind == kind {
                return NSRect(x: cursor, y: 0, width: width, height: height)
            }
            cursor += width + gapWidth
        }
        return nil
    }
}

@MainActor
final class CombinedStatusItemController: NSObject {
    private let statusItem: NSStatusItem
    private let orderProvider: () -> [StatusItemKind]
    private let visibilityProvider: () -> VisibleItems
    private let spacingProvider: () -> CGFloat
    private let stopwatchTextProvider: () -> String
    private let pomodoroTextProvider: () -> String
    private let primaryAction: (StatusItemKind) -> Void
    private let resetAction: (StatusItemKind) -> Void
    private let menuPresenter: (StatusItemKind, NSStatusItem) -> Void

    private var secondaryPressStartedAt: Date?
    private var secondaryPressedKind: StatusItemKind?
    private var longPressDidFire = false
    private var longPressWorkItem: DispatchWorkItem?
    private var currentLayout = CombinedStatusItemLayout(segments: [], segmentWidths: [], gapWidth: 0)

    init(
        orderProvider: @escaping () -> [StatusItemKind],
        visibilityProvider: @escaping () -> VisibleItems,
        spacingProvider: @escaping () -> CGFloat,
        stopwatchTextProvider: @escaping () -> String,
        pomodoroTextProvider: @escaping () -> String,
        primaryAction: @escaping (StatusItemKind) -> Void,
        resetAction: @escaping (StatusItemKind) -> Void,
        menuPresenter: @escaping (StatusItemKind, NSStatusItem) -> Void
    ) {
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.orderProvider = orderProvider
        self.visibilityProvider = visibilityProvider
        self.spacingProvider = spacingProvider
        self.stopwatchTextProvider = stopwatchTextProvider
        self.pomodoroTextProvider = pomodoroTextProvider
        self.primaryAction = primaryAction
        self.resetAction = resetAction
        self.menuPresenter = menuPresenter
        super.init()
        configureButton()
        refreshTitle()
    }

    func removeFromStatusBar() {
        NSStatusBar.system.removeStatusItem(statusItem)
    }

    func refreshTitle() {
        guard let button = statusItem.button else { return }

        let gapString = self.gapString(for: spacingProvider())
        let segments = CombinedStatusSegments.make(
            order: orderProvider(),
            visibility: visibilityProvider(),
            stopwatchText: stopwatchTextProvider(),
            pomodoroText: pomodoroTextProvider()
        )
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .regular),
        ]
        let widths = segments.map { width(for: $0.text, attributes: attributes) }
        let renderedGapWidth = width(for: gapString, attributes: attributes)
        currentLayout = CombinedStatusItemLayout(
            segments: segments,
            segmentWidths: widths,
            gapWidth: renderedGapWidth
        )

        let combined = NSMutableAttributedString()
        for (index, segment) in segments.enumerated() {
            if index > 0 {
                combined.append(NSAttributedString(string: gapString, attributes: attributes))
            }
            combined.append(NSAttributedString(string: segment.text, attributes: attributes))
        }
        button.attributedTitle = combined
    }

    @objc
    private func handleClick() {
        guard let event = NSApp.currentEvent else { return }
        guard let hitKind = hitKind(for: event) else { return }

        switch event.type {
        case .leftMouseUp:
            if event.modifierFlags.contains(.control) {
                showMenu(for: hitKind)
            } else {
                primaryAction(hitKind)
            }
        case .rightMouseDown:
            beginSecondaryPress(for: hitKind)
        case .rightMouseUp:
            endSecondaryPress(fallbackKind: hitKind)
        default:
            return
        }
    }

    private func beginSecondaryPress(for kind: StatusItemKind) {
        secondaryPressStartedAt = Date()
        secondaryPressedKind = kind
        longPressDidFire = false

        let workItem = DispatchWorkItem { [weak self] in
            guard let self, let kind = self.secondaryPressedKind else { return }
            self.longPressDidFire = true
            self.resetAction(kind)
        }

        longPressWorkItem?.cancel()
        longPressWorkItem = workItem
        DispatchQueue.main.asyncAfter(
            deadline: .now() + SecondaryPressOutcome.longPressThreshold,
            execute: workItem
        )
    }

    private func endSecondaryPress(fallbackKind: StatusItemKind) {
        let startedAt = secondaryPressStartedAt ?? Date()
        let kind = secondaryPressedKind ?? fallbackKind
        let outcome = SecondaryPressOutcome.from(
            pressDuration: Date().timeIntervalSince(startedAt)
        )

        longPressWorkItem?.cancel()
        longPressWorkItem = nil
        secondaryPressStartedAt = nil
        secondaryPressedKind = nil

        switch outcome {
        case .showMenu:
            showMenu(for: kind)
        case .reset:
            if !longPressDidFire {
                resetAction(kind)
            }
            longPressDidFire = false
        }
    }

    private func showMenu(for kind: StatusItemKind) {
        if longPressDidFire {
            longPressDidFire = false
            return
        }

        menuPresenter(kind, statusItem)
    }

    private func hitKind(for event: NSEvent) -> StatusItemKind? {
        guard let button = statusItem.button else { return nil }
        let point = button.convert(event.locationInWindow, from: nil)
        let contentOriginX = max(0, (button.bounds.width - currentLayout.totalWidth) / 2)
        return currentLayout.segment(atX: point.x, contentOriginX: contentOriginX)?.kind
    }

    private func width(for text: String, attributes: [NSAttributedString.Key: Any]) -> CGFloat {
        ceil((text as NSString).size(withAttributes: attributes).width)
    }

    private func gapString(for gap: CGFloat) -> String {
        switch gap {
        case ..<4:
            return " "
        case ..<10:
            return "  "
        default:
            return "   "
        }
    }

    private func configureButton() {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(handleClick)
        button.sendAction(on: [.leftMouseUp, .rightMouseDown, .rightMouseUp])
    }
}

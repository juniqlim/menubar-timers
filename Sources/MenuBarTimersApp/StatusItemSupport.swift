import AppKit

enum StatusItemKind: Equatable {
    case stopwatch
    case pomodoro
}

enum StatusItemMenuPresentationStyle: Equatable {
    case ownedByStatusItem
}

let statusItemMenuPresentationStyle: StatusItemMenuPresentationStyle = .ownedByStatusItem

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

@MainActor
final class StatusItemController: NSObject {
    private let statusItem: NSStatusItem
    private let titleProvider: () -> String
    private let primaryAction: () -> Void
    private let resetAction: () -> Void
    private let menuProvider: () -> NSMenu

    private var secondaryPressStartedAt: Date?
    private var longPressDidFire = false
    private var longPressWorkItem: DispatchWorkItem?
    private var activeMenu: NSMenu?

    init(
        titleProvider: @escaping () -> String,
        primaryAction: @escaping () -> Void,
        resetAction: @escaping () -> Void,
        menuProvider: @escaping () -> NSMenu
    ) {
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.titleProvider = titleProvider
        self.primaryAction = primaryAction
        self.resetAction = resetAction
        self.menuProvider = menuProvider
        super.init()
        configureButton()
        refreshTitle()
    }

    func removeFromStatusBar() {
        NSStatusBar.system.removeStatusItem(statusItem)
    }

    func refreshTitle() {
        guard let button = statusItem.button else { return }
        button.attributedTitle = NSAttributedString(
            string: titleProvider(),
            attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .regular),
            ]
        )
    }

    @objc
    private func handleClick() {
        guard let event = NSApp.currentEvent else { return }

        switch event.type {
        case .leftMouseUp:
            if event.modifierFlags.contains(.control) {
                showMenu(with: event)
            } else {
                primaryAction()
            }
        case .rightMouseDown:
            beginSecondaryPress()
        case .rightMouseUp:
            endSecondaryPress(using: event)
        default:
            return
        }
    }

    private func beginSecondaryPress() {
        secondaryPressStartedAt = Date()
        longPressDidFire = false

        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.longPressDidFire = true
            self.resetAction()
        }

        longPressWorkItem?.cancel()
        longPressWorkItem = workItem
        DispatchQueue.main.asyncAfter(
            deadline: .now() + SecondaryPressOutcome.longPressThreshold,
            execute: workItem
        )
    }

    private func endSecondaryPress(using event: NSEvent) {
        let startedAt = secondaryPressStartedAt ?? Date()
        let outcome = SecondaryPressOutcome.from(
            pressDuration: Date().timeIntervalSince(startedAt)
        )

        longPressWorkItem?.cancel()
        longPressWorkItem = nil
        secondaryPressStartedAt = nil

        switch outcome {
        case .showMenu:
            showMenu(with: event)
        case .reset:
            if !longPressDidFire {
                resetAction()
            }
            longPressDidFire = false
        }
    }

    private func showMenu(with event: NSEvent) {
        if longPressDidFire {
            longPressDidFire = false
            return
        }

        guard let button = statusItem.button else { return }
        let menu = menuProvider()
        menu.delegate = self
        activeMenu = menu
        statusItem.menu = menu
        button.performClick(nil)
    }

    private func configureButton() {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(handleClick)
        button.sendAction(on: [.leftMouseUp, .rightMouseDown, .rightMouseUp])
    }
}

extension StatusItemController: NSMenuDelegate {
    func menuDidClose(_ menu: NSMenu) {
        if activeMenu === menu {
            statusItem.menu = nil
            activeMenu = nil
        }
    }
}

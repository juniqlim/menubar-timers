import AppKit
import SwiftUI

@main
struct MenuBarTimersApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = TimerStore.shared
    private var combinedItem: CombinedStatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        buildStatusItem()

        store.onUpdate = { [weak self] in
            self?.refreshStatusItem()
        }
        refreshStatusItem()
    }

    private func buildStatusItem() {
        combinedItem?.removeFromStatusBar()
        combinedItem = CombinedStatusItemController(
            orderProvider: { [weak store] in
                store?.settings.statusItemCreationOrder ?? [.stopwatch, .pomodoro]
            },
            visibilityProvider: { [weak store] in
                store?.settings.visibleItems ?? .both
            },
            spacingProvider: { [weak store] in
                store?.settings.segmentSpacing.points ?? SegmentSpacing.compact.points
            },
            stopwatchTextProvider: { [weak store] in
                guard let store else { return "⏱ --:--" }
                return StatusItemTitle.stopwatch(timeText: store.stopwatchDisplayText)
            },
            pomodoroTextProvider: { [weak store] in
                guard let store else { return "🍅 --:--" }
                return StatusItemTitle.pomodoro(timeText: store.pomodoroDisplayText)
            },
            primaryAction: { [weak self] kind in
                self?.handlePrimaryAction(for: kind)
            },
            resetAction: { [weak self] kind in
                self?.handleReset(for: kind)
            },
            menuPresenter: { [weak self] kind, statusItem in
                self?.showMenu(for: kind, statusItem: statusItem)
            }
        )
    }

    private func refreshStatusItem() {
        combinedItem?.refreshTitle()
    }

    private func handlePrimaryAction(for itemKind: StatusItemKind) {
        switch itemKind {
        case .stopwatch:
            store.toggleStopwatch()
        case .pomodoro:
            store.togglePomodoro()
        }
    }

    private func handleReset(for itemKind: StatusItemKind) {
        switch itemKind {
        case .stopwatch:
            store.resetStopwatch()
        case .pomodoro:
            store.resetPomodoro()
        }
    }

    private func showMenu(for itemKind: StatusItemKind, statusItem: NSStatusItem) {
        let menu = makeMenu(for: itemKind)
        statusItem.button?.highlight(true)
        statusItem.popUpMenu(menu)
        statusItem.button?.highlight(false)
    }

    private func makeMenu(for itemKind: StatusItemKind) -> NSMenu {
        let menu = NSMenu()
        menu.autoenablesItems = false

        let resetItem = NSMenuItem(title: resetTitle(for: itemKind), action: #selector(handleMenuReset(_:)), keyEquivalent: "")
        resetItem.target = self
        resetItem.representedObject = itemKind
        menu.addItem(resetItem)

        menu.addItem(.separator())
        menu.addItem(makeOrderMenuItem())
        menu.addItem(makePomodoroMenuItem())
        menu.addItem(makeSpacingMenuItem())
        menu.addItem(makeVisibleMenuItem())

        let notificationsItem = NSMenuItem(title: "Notifications", action: #selector(toggleNotifications), keyEquivalent: "")
        notificationsItem.target = self
        notificationsItem.state = store.settings.notificationsEnabled ? .on : .off
        menu.addItem(notificationsItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(handleQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        return menu
    }

    private func makeOrderMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: "Order", action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        for option in StatusItemOrder.allCases {
            let subitem = NSMenuItem(title: option.title, action: #selector(selectOrder(_:)), keyEquivalent: "")
            subitem.target = self
            subitem.representedObject = option.rawValue
            subitem.state = store.settings.itemOrder == option ? .on : .off
            submenu.addItem(subitem)
        }
        item.submenu = submenu
        return item
    }

    private func makePomodoroMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: "Pomodoro", action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        for minutes in AppSettings.presetMinutes {
            let subitem = NSMenuItem(title: "\(minutes) min", action: #selector(selectPomodoroMinutes(_:)), keyEquivalent: "")
            subitem.target = self
            subitem.tag = minutes
            subitem.state = store.settings.pomodoroMinutes == minutes ? .on : .off
            submenu.addItem(subitem)
        }
        item.submenu = submenu
        return item
    }

    private func makeSpacingMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: "Spacing", action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        for option in SegmentSpacing.allCases {
            let subitem = NSMenuItem(title: option.title, action: #selector(selectSpacing(_:)), keyEquivalent: "")
            subitem.target = self
            subitem.representedObject = option.rawValue
            subitem.state = store.settings.segmentSpacing == option ? .on : .off
            submenu.addItem(subitem)
        }
        item.submenu = submenu
        return item
    }

    private func makeVisibleMenuItem() -> NSMenuItem {
        let item = NSMenuItem(title: "Visible", action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        for option in VisibleItems.allCases {
            let subitem = NSMenuItem(title: option.title, action: #selector(selectVisibleItems(_:)), keyEquivalent: "")
            subitem.target = self
            subitem.representedObject = option.rawValue
            subitem.state = store.settings.visibleItems == option ? .on : .off
            submenu.addItem(subitem)
        }
        item.submenu = submenu
        return item
    }

    private func resetTitle(for kind: StatusItemKind) -> String {
        switch kind {
        case .stopwatch:
            return "Reset Stopwatch"
        case .pomodoro:
            return "Reset Pomodoro"
        }
    }

    @objc
    private func handleMenuReset(_ sender: NSMenuItem) {
        guard let itemKind = sender.representedObject as? StatusItemKind else { return }
        handleReset(for: itemKind)
    }

    @objc
    private func selectOrder(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String, let option = StatusItemOrder(rawValue: rawValue) else { return }
        store.updateItemOrder(option)
    }

    @objc
    private func selectPomodoroMinutes(_ sender: NSMenuItem) {
        store.updatePomodoroMinutes(sender.tag)
    }

    @objc
    private func selectSpacing(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String, let option = SegmentSpacing(rawValue: rawValue) else { return }
        store.settings.segmentSpacing = option
    }

    @objc
    private func selectVisibleItems(_ sender: NSMenuItem) {
        guard let rawValue = sender.representedObject as? String, let option = VisibleItems(rawValue: rawValue) else { return }
        store.settings.visibleItems = option
    }

    @objc
    private func toggleNotifications() {
        store.settings.notificationsEnabled.toggle()
    }

    @objc
    private func handleQuit() {
        NSApp.terminate(nil)
    }
}

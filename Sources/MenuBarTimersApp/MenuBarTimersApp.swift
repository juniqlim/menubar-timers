import AppKit
import SwiftUI

@main
struct MenuBarTimersApp: App {
    @StateObject private var store = TimerStore.shared
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = TimerStore.shared
    private var stopwatchItem: StatusItemController?
    private var pomodoroItem: StatusItemController?
    private var currentCreationOrder: [StatusItemKind] = []
    private var settingsWindowController: NSWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        rebuildStatusItems()

        store.onUpdate = { [weak self] in
            self?.handleStoreUpdate()
        }
        refreshStatusItems()
    }

    private func handleStoreUpdate() {
        let newOrder = store.settings.statusItemCreationOrder
        if newOrder != currentCreationOrder {
            rebuildStatusItems()
        }
        refreshStatusItems()
    }

    private func rebuildStatusItems() {
        stopwatchItem?.removeFromStatusBar()
        pomodoroItem?.removeFromStatusBar()
        stopwatchItem = nil
        pomodoroItem = nil

        currentCreationOrder = store.settings.statusItemCreationOrder

        for itemKind in currentCreationOrder {
            switch itemKind {
            case .stopwatch:
                stopwatchItem = StatusItemController(
                    titleProvider: { [weak store] in
                        guard let store else { return "⏱ --:--" }
                        return StatusItemTitle.stopwatch(timeText: store.stopwatchDisplayText)
                    },
                    primaryAction: { [weak store] in
                        store?.toggleStopwatch()
                    },
                    resetAction: { [weak store] in
                        store?.resetStopwatch()
                    },
                    menuProvider: { [weak self] in
                        self?.makeMenu(for: .stopwatch) ?? NSMenu()
                    }
                )
            case .pomodoro:
                pomodoroItem = StatusItemController(
                    titleProvider: { [weak store] in
                        guard let store else { return "🍅 --:--" }
                        return StatusItemTitle.pomodoro(timeText: store.pomodoroDisplayText)
                    },
                    primaryAction: { [weak store] in
                        store?.togglePomodoro()
                    },
                    resetAction: { [weak store] in
                        store?.resetPomodoro()
                    },
                    menuProvider: { [weak self] in
                        self?.makeMenu(for: .pomodoro) ?? NSMenu()
                    }
                )
            }
        }
    }

    private func refreshStatusItems() {
        stopwatchItem?.refreshTitle()
        pomodoroItem?.refreshTitle()
    }

    private func makeMenu(for itemKind: StatusItemKind) -> NSMenu {
        let menu = NSMenu()

        let resetTitle = itemKind == .stopwatch ? "Reset Stopwatch" : "Reset Pomodoro"
        let resetItem = NSMenuItem(title: resetTitle, action: #selector(handleMenuReset(_:)), keyEquivalent: "")
        resetItem.target = self
        resetItem.representedObject = itemKind
        menu.addItem(resetItem)

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: "Open Settings", action: #selector(openSettingsWindow), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        return menu
    }

    @objc
    private func handleMenuReset(_ sender: NSMenuItem) {
        guard let itemKind = sender.representedObject as? StatusItemKind else { return }
        switch itemKind {
        case .stopwatch:
            store.resetStopwatch()
        case .pomodoro:
            store.resetPomodoro()
        }
    }

    @objc
    private func openSettingsWindow() {
        NSApp.activate(ignoringOtherApps: true)
        if settingsWindowController == nil {
            let hostingController = NSHostingController(rootView: SettingsView(store: store))
            let window = NSWindow(
                contentRect: settingsWindowFrame,
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            window.title = settingsWindowTitle
            window.center()
            window.contentViewController = hostingController
            settingsWindowController = NSWindowController(window: window)
        }
        settingsWindowController?.showWindow(nil)
        settingsWindowController?.window?.makeKeyAndOrderFront(nil)
    }
}

let settingsWindowTitle = "Settings"
let settingsWindowFrame = NSRect(x: 0, y: 0, width: 320, height: 180)

struct SettingsView: View {
    @ObservedObject var store: TimerStore

    var body: some View {
        Form {
            Picker("Order", selection: Binding(
                get: { store.settings.itemOrder },
                set: { store.updateItemOrder($0) }
            )) {
                ForEach(StatusItemOrder.allCases, id: \.self) { itemOrder in
                    Text(itemOrder.title).tag(itemOrder)
                }
            }

            Picker("Pomodoro", selection: Binding(
                get: { store.settings.pomodoroMinutes },
                set: { store.updatePomodoroMinutes($0) }
            )) {
                ForEach(AppSettings.presetMinutes, id: \.self) { minutes in
                    Text("\(minutes) min").tag(minutes)
                }
            }

            Toggle("Notifications", isOn: Binding(
                get: { store.settings.notificationsEnabled },
                set: { store.settings.notificationsEnabled = $0 }
            ))
        }
        .padding(20)
        .frame(width: 320)
    }
}

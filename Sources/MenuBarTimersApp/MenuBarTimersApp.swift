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
    private var combinedItem: CombinedStatusItemController?
    private var settingsWindowController: NSWindowController?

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
            menuProvider: { [weak self] kind in
                self?.makeMenu(for: kind) ?? NSMenu()
            }
        )
    }

    private func refreshStatusItem() {
        combinedItem?.refreshTitle()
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
        handleReset(for: itemKind)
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

            Picker("Spacing", selection: Binding(
                get: { store.settings.segmentSpacing },
                set: { store.settings.segmentSpacing = $0 }
            )) {
                ForEach(SegmentSpacing.allCases, id: \.self) { spacing in
                    Text(spacing.title).tag(spacing)
                }
            }

            Picker("Visible", selection: Binding(
                get: { store.settings.visibleItems },
                set: { store.settings.visibleItems = $0 }
            )) {
                ForEach(VisibleItems.allCases, id: \.self) { visibleItems in
                    Text(visibleItems.title).tag(visibleItems)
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

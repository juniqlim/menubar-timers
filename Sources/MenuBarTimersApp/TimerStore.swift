import AppKit
import Combine
import Foundation
import TimersCore
import UserNotifications

@MainActor
final class TimerStore: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = TimerStore()

    private(set) var stopwatch = StopwatchTimer()
    private(set) var pomodoro: PomodoroTimer
    @Published var settings: AppSettings {
        didSet {
            persistSettings()
            if settings.notificationsEnabled {
                requestNotificationPermissionIfNeeded()
            }
            notifyUpdated()
        }
    }
    var onUpdate: (() -> Void)?

    private let notificationCenter: UNUserNotificationCenter?
    private let settingsKey = "timers.settings"
    private let defaults: UserDefaults
    private var ticker: Timer?
    private var hasDeliveredCompletionNotification = false

    init(
        notificationCenter: UNUserNotificationCenter? = TimerStore.makeNotificationCenter(),
        defaults: UserDefaults = .standard
    ) {
        self.notificationCenter = notificationCenter
        self.defaults = defaults
        let initialSettings: AppSettings

        if
            let data = defaults.data(forKey: settingsKey),
            let stored = try? JSONDecoder().decode(AppSettings.self, from: data)
        {
            initialSettings = stored
        } else {
            initialSettings = .default
        }

        self.settings = initialSettings
        self.pomodoro = PomodoroTimer(duration: TimeInterval(initialSettings.pomodoroMinutes * 60))
        super.init()
        notificationCenter?.delegate = self
        requestNotificationPermissionIfNeeded()
        startTicker()
    }

    var stopwatchDisplayText: String {
        TimeFormatter.formatElapsed(seconds: stopwatch.elapsed())
    }

    var pomodoroDisplayText: String {
        TimeFormatter.formatRemaining(seconds: pomodoro.remaining())
    }

    func toggleStopwatch() {
        if stopwatch.isRunning {
            stopwatch.pause()
        } else {
            stopwatch.start()
        }
        notifyUpdated()
    }

    func resetStopwatch() {
        stopwatch.reset()
        notifyUpdated()
    }

    func togglePomodoro() {
        if pomodoro.isRunning {
            pomodoro.pause()
        } else {
            if pomodoro.isCompleted() {
                pomodoro.reset()
            }
            pomodoro.start()
            hasDeliveredCompletionNotification = false
        }
        notifyUpdated()
    }

    func resetPomodoro() {
        pomodoro = PomodoroTimer(duration: TimeInterval(settings.pomodoroMinutes * 60))
        hasDeliveredCompletionNotification = false
        notifyUpdated()
    }

    func updatePomodoroMinutes(_ minutes: Int) {
        settings.pomodoroMinutes = minutes
        resetPomodoro()
    }

    func updateItemOrder(_ itemOrder: StatusItemOrder) {
        settings.itemOrder = itemOrder
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    private func persistSettings() {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        defaults.set(data, forKey: settingsKey)
    }

    private func requestNotificationPermissionIfNeeded() {
        guard settings.notificationsEnabled else { return }
        notificationCenter?.requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
    }

    private func startTicker() {
        ticker = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        if let ticker {
            RunLoop.main.add(ticker, forMode: .common)
        }
    }

    private func tick() {
        notifyUpdated()

        guard pomodoro.isRunning else { return }
        guard pomodoro.isCompleted(), !hasDeliveredCompletionNotification else { return }

        pomodoro.pause()
        hasDeliveredCompletionNotification = true
        notifyUpdated()
        deliverPomodoroNotification()
    }

    private func deliverPomodoroNotification() {
        guard settings.notificationsEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "Pomodoro complete"
        content.body = "Finished at \(clockString(from: .now))."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "pomodoro-complete",
            content: content,
            trigger: nil
        )

        notificationCenter?.add(request)
    }

    private func clockString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }

    nonisolated private static func makeNotificationCenter() -> UNUserNotificationCenter? {
        guard Bundle.main.bundleURL.pathExtension == "app" else {
            return nil
        }

        return .current()
    }

    private func notifyUpdated() {
        objectWillChange.send()
        onUpdate?()
    }
}

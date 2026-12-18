import Foundation
import UserNotifications

/// 每日溫柔提醒通知管理器（本機排程，零打擾、可自由設定時間）
@MainActor
final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published var isDailyReminderEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isDailyReminderEnabled, forKey: enabledKey)
            Task { await syncSchedule() }
        }
    }

    @Published var reminderHour: Int {
        didSet {
            UserDefaults.standard.set(reminderHour, forKey: hourKey)
            if isDailyReminderEnabled {
                Task { await syncSchedule() }
            }
        }
    }

    @Published var reminderMinute: Int {
        didSet {
            UserDefaults.standard.set(reminderMinute, forKey: minuteKey)
            if isDailyReminderEnabled {
                Task { await syncSchedule() }
            }
        }
    }

    @Published private(set) var permissionDenied = false

    private let enabledKey = "sala_daily_reminder_enabled_v1"
    private let hourKey = "sala_daily_reminder_hour_v1"
    private let minuteKey = "sala_daily_reminder_minute_v1"
    private let dailyIdentifier = "sala_daily_tarot_reminder"

    private init() {
        self.isDailyReminderEnabled = UserDefaults.standard.bool(forKey: enabledKey)
        let savedHour = UserDefaults.standard.object(forKey: hourKey) as? Int
        let savedMin = UserDefaults.standard.object(forKey: minuteKey) as? Int
        self.reminderHour = savedHour ?? 8
        self.reminderMinute = savedMin ?? 30
    }

    var formattedTime: String {
        String(format: "%02d:%02d", reminderHour, reminderMinute)
    }

    func syncSchedule() async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [dailyIdentifier])

        guard isDailyReminderEnabled else { return }

        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            permissionDenied = !granted
            guard granted else {
                isDailyReminderEnabled = false
                return
            }

            let content = UNMutableNotificationContent()
            content.title = "Sala · 今日指引已準備好"
            content.body = "深呼吸一下，來抽一張屬於今天的韋特塔羅與幸運心態吧。"
            content.sound = .default

            var comps = DateComponents()
            comps.hour = reminderHour
            comps.minute = reminderMinute

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let request = UNNotificationRequest(identifier: dailyIdentifier, content: content, trigger: trigger)
            try await center.add(request)
        } catch {
            permissionDenied = true
        }
    }
}

import SwiftUI
import UserNotifications

@main
struct AdhkarApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.layoutDirection, .rightToLeft)
                .task { await NotificationManager.shared.requestAndSchedule() }
        }
    }
}

final class NotificationManager {
    static let shared = NotificationManager()

    func requestAndSchedule() async {
        let center = UNUserNotificationCenter.current()
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        schedule()
    }

    private func todayKey(_ kind: String) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        return "done-\(kind)-\(f.string(from: Date()))"
    }

    func markDone(_ kind: String) {
        UserDefaults.standard.set(true, forKey: todayKey(kind))
        schedule()
    }

    func isDone(_ kind: String) -> Bool {
        UserDefaults.standard.bool(forKey: todayKey(kind))
    }

    func schedule() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let d = UserDefaults.standard
        let morningOn = d.object(forKey: "morningOn") as? Bool ?? true
        let eveningOn = d.object(forKey: "eveningOn") as? Bool ?? true
        let duasOn = d.object(forKey: "duasOn") as? Bool ?? true
        let morningHour = d.object(forKey: "morningHour") as? Int ?? 6
        let eveningHour = d.object(forKey: "eveningHour") as? Int ?? 17

        // تذكير كل ربع ساعة من وقت الأذكار حتى 4 ساعات بعده، ويتوقف لليوم عند تعليم «قريتها»
        if morningOn && !isDone("morning") {
            for i in 0..<16 {
                let total = morningHour * 60 + i * 15
                add(id: "morning-\(i)", title: "أذكار الصباح 🌅",
                    body: "لا تنسَ أذكار الصباح، حفظك الله ورعاك. افتح التطبيق وعلّم «قريتها» لإيقاف التذكير اليوم",
                    hour: (total / 60) % 24, minute: total % 60)
            }
        }
        if eveningOn && !isDone("evening") {
            for i in 0..<16 {
                let total = eveningHour * 60 + i * 15
                add(id: "evening-\(i)", title: "أذكار المساء 🌙",
                    body: "حان وقت أذكار المساء، تقبل الله منك. افتح التطبيق وعلّم «قريتها» لإيقاف التذكير اليوم",
                    hour: (total / 60) % 24, minute: total % 60)
            }
        }
        if duasOn {
            // إشعارات أدعية كل ربع ساعة من 8 صباحًا إلى 10 مساءً (تنبيه: iOS يسمح بحد أقصى 64 إشعارًا مجدولًا،
            // لذا تُجدول أول 24 إشعارًا قادمًا وتُعاد جدولتها عند فتح التطبيق)
            let now = Date()
            let cal = Calendar.current
            var slots: [Date] = []
            for dayOffset in 0...1 {
                guard let day = cal.date(byAdding: .day, value: dayOffset, to: cal.startOfDay(for: now)) else { continue }
                for minuteOfDay in stride(from: 8 * 60, through: 22 * 60, by: 15) {
                    if let date = cal.date(byAdding: .minute, value: minuteOfDay, to: day), date > now {
                        slots.append(date)
                    }
                }
            }
            for (i, date) in slots.prefix(24).enumerated() {
                let dua = AdhkarData.duas[i % AdhkarData.duas.count]
                addOnce(id: "dua-\(i)", title: "دعاء 🤲", body: dua, date: date)
            }
        }
    }

    private func add(id: String, title: String, body: String, hour: Int, minute: Int) {
        let content = UNMutableNotificationContent()
        content.title = title; content.body = body; content.sound = .default
        var components = DateComponents(); components.hour = hour; components.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    private func addOnce(id: String, title: String, body: String, date: Date) {
        let content = UNMutableNotificationContent()
        content.title = title; content.body = body; content.sound = .default
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}

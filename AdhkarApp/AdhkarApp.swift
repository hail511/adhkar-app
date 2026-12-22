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

    func schedule() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let d = UserDefaults.standard
        let morningOn = d.object(forKey: "morningOn") as? Bool ?? true
        let eveningOn = d.object(forKey: "eveningOn") as? Bool ?? true
        let duasOn = d.object(forKey: "duasOn") as? Bool ?? true
        let morningHour = d.object(forKey: "morningHour") as? Int ?? 6
        let eveningHour = d.object(forKey: "eveningHour") as? Int ?? 17
        let intervalHours = d.object(forKey: "duaInterval") as? Int ?? 3

        if morningOn {
            add(id: "morning", title: "أذكار الصباح 🌅",
                body: "ابدأ يومك بأذكار الصباح، حفظك الله ورعاك",
                hour: morningHour, minute: 0)
        }
        if eveningOn {
            add(id: "evening", title: "أذكار المساء 🌙",
                body: "حان وقت أذكار المساء، تقبل الله منك",
                hour: eveningHour, minute: 0)
        }
        if duasOn {
            // إشعارات أدعية دورية خلال اليوم (من 8 صباحًا إلى 10 مساءً)
            var index = 0
            var hour = 8
            while hour <= 22 {
                let dua = AdhkarData.duas[index % AdhkarData.duas.count]
                add(id: "dua-\(hour)", title: "دعاء 🤲", body: dua, hour: hour, minute: 0)
                hour += max(1, intervalHours)
                index += 1
            }
        }
    }

    private func add(id: String, title: String, body: String, hour: Int, minute: Int) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}

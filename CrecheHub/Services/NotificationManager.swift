import Foundation
import UserNotifications
import Combine

final class NotificationManager: ObservableObject {
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined

    private let center = UNUserNotificationCenter.current()
    private let dropOffPrefix = "crechehub.dropoff."
    private let pickUpPrefix = "crechehub.pickup."

    init() {
        refreshAuthorizationStatus()
    }

    func refreshAuthorizationStatus() {
        center.getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.authorizationStatus = settings.authorizationStatus
            }
        }
    }

    func syncReminders(
        dropOffEnabled: Bool,
        dropOffTime: Date,
        pickUpEnabled: Bool,
        pickUpTime: Date
    ) {
        guard dropOffEnabled || pickUpEnabled else {
            cancelAllReminders()
            return
        }

        center.requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, _ in
            guard let self = self else { return }
            DispatchQueue.main.async {
                self.refreshAuthorizationStatus()
            }
            guard granted else { return }

            self.cancelAllReminders()

            if dropOffEnabled {
                self.scheduleWeekdayReminders(
                    prefix: self.dropOffPrefix,
                    time: dropOffTime,
                    title: "Morning Creche Drop-Off",
                    body: "Check your daily bag checklist and sign in on CrecheHub."
                )
            }

            if pickUpEnabled {
                self.scheduleWeekdayReminders(
                    prefix: self.pickUpPrefix,
                    time: pickUpTime,
                    title: "Afternoon Creche Pick-Up",
                    body: "Time for creche pick-up. Review today's updates on CrecheHub."
                )
            }
        }
    }

    func cancelAllReminders() {
        let weekdays = 2...6 // Monday (2) through Friday (6)
        let ids = weekdays.flatMap { ["\(dropOffPrefix)\($0)", "\(pickUpPrefix)\($0)"] }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    private func scheduleWeekdayReminders(prefix: String, time: Date, title: String, body: String) {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: time)
        let hour = comps.hour ?? 7
        let minute = comps.minute ?? 30

        for weekday in 2...6 {
            var triggerDate = DateComponents()
            triggerDate.weekday = weekday
            triggerDate.hour = hour
            triggerDate.minute = minute

            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: triggerDate, repeats: true)
            let request = UNNotificationRequest(
                identifier: "\(prefix)\(weekday)",
                content: content,
                trigger: trigger
            )
            center.add(request)
        }
    }
}

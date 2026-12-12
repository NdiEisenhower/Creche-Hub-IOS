import Foundation
import UIKit
import UserNotifications
import Combine
import FirebaseCore
import FirebaseAnalytics
import FirebaseMessaging

final class FirebaseManager: NSObject, ObservableObject {
    static let shared = FirebaseManager()

    @Published private(set) var isConfigured: Bool = false
    @Published private(set) var fcmToken: String?
    @Published private(set) var pushAuthorizationStatus: UNAuthorizationStatus = .notDetermined
    @Published var pendingDeepLinkURL: URL?

    private override init() {
        super.init()
    }

    func configure() {
        guard !isConfigured else { return }
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
        Messaging.messaging().delegate = self
        isConfigured = true
        refreshPushStatus()
        logEvent("app_launched")
    }

    func refreshPushStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.pushAuthorizationStatus = settings.authorizationStatus
                if settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            }
        }
    }

    func requestPushAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { [weak self] granted, error in
            DispatchQueue.main.async {
                self?.refreshPushStatus()
                self?.logEvent("push_permission_prompt", parameters: [
                    "granted": granted,
                    "has_error": error != nil
                ])
                if granted {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            }
        }
    }

    func updateAPNsToken(_ deviceToken: Data) {
        Messaging.messaging().apnsToken = deviceToken
    }

    func syncRoleTopic(_ mode: PortalMode) {
        guard isConfigured else { return }
        switch mode {
        case .parent:
            Messaging.messaging().subscribe(toTopic: "parent")
            Messaging.messaging().unsubscribe(fromTopic: "staff")
        case .staff:
            Messaging.messaging().subscribe(toTopic: "staff")
            Messaging.messaging().unsubscribe(fromTopic: "parent")
        case .guest:
            break
        }
    }

    func handleNotificationUserInfo(_ userInfo: [AnyHashable: Any]) {
        logEvent("push_notification_opened")
        let candidateKeys = ["url", "link", "click_action", "gcm.notification.url"]
        for key in candidateKeys {
            if let raw = userInfo[key] as? String,
               let url = URL(string: raw.trimmingCharacters(in: .whitespacesAndNewlines)),
               let scheme = url.scheme?.lowercased(),
               scheme == "https" || scheme == "http" {
                DispatchQueue.main.async {
                    self.pendingDeepLinkURL = url
                }
                return
            }
        }
    }

    // MARK: - Firebase Analytics

    func logScreen(_ screenName: String) {
        guard isConfigured else { return }
        Analytics.logEvent(AnalyticsEventScreenView, parameters: [
            AnalyticsParameterScreenName: screenName,
            AnalyticsParameterScreenClass: "SwiftUI"
        ])
    }

    func logLogin(role: LoginRole, method: String) {
        guard isConfigured else { return }
        Analytics.logEvent(AnalyticsEventLogin, parameters: [
            AnalyticsParameterMethod: "\(role.rawValue)_\(method)"
        ])
    }

    func logEvent(_ name: String, parameters: [String: Any]? = nil) {
        guard isConfigured else { return }
        Analytics.logEvent(name, parameters: parameters)
    }
}

extension FirebaseManager: MessagingDelegate {
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        DispatchQueue.main.async {
            self.fcmToken = fcmToken
        }
        guard let token = fcmToken, !token.isEmpty else { return }
        messaging.subscribe(toTopic: "all_users")
        logEvent("fcm_token_registered")
    }
}

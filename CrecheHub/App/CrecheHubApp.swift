import SwiftUI

@main
struct CrecheHubApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    @StateObject private var settings: AppSettings
    @StateObject private var networkMonitor = NetworkMonitor()
    @StateObject private var authManager = BiometricAuthManager()
    @StateObject private var notificationManager = NotificationManager()
    @StateObject private var checklistStore = ChecklistStore()
    @StateObject private var webStore: WebTabStore
    @StateObject private var firebaseManager = FirebaseManager.shared

    @Environment(\.scenePhase) private var scenePhase

    init() {
        let loadedSettings = AppSettings()
        _settings = StateObject(wrappedValue: loadedSettings)
        _webStore = StateObject(wrappedValue: WebTabStore(initialZoom: loadedSettings.webTextZoom))
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(settings)
                .environmentObject(networkMonitor)
                .environmentObject(authManager)
                .environmentObject(notificationManager)
                .environmentObject(checklistStore)
                .environmentObject(webStore)
                .environmentObject(firebaseManager)
                .preferredColorScheme(settings.colorScheme)
                .accentColor(CrecheTheme.lagoon)
                .onAppear {
                    if settings.biometricLockEnabled {
                        authManager.lockIfEnabled(true)
                    }
                    firebaseManager.refreshPushStatus()
                }
                .onChange(of: scenePhase) { newPhase in
                    if newPhase == .background && settings.biometricLockEnabled {
                        authManager.lockIfEnabled(true)
                    } else if newPhase == .active {
                        firebaseManager.refreshPushStatus()
                    }
                }
        }
    }
}

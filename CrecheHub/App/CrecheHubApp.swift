import SwiftUI

@main
struct CrecheHubApp: App {
    @StateObject private var settings: AppSettings
    @StateObject private var networkMonitor = NetworkMonitor()
    @StateObject private var authManager = BiometricAuthManager()
    @StateObject private var notificationManager = NotificationManager()
    @StateObject private var checklistStore = ChecklistStore()
    @StateObject private var webStore: WebTabStore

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
                .preferredColorScheme(settings.colorScheme)
                .accentColor(CrecheTheme.lagoon)
                .onAppear {
                    if settings.biometricLockEnabled {
                        authManager.lockIfEnabled(true)
                    }
                }
                .onChange(of: scenePhase) { newPhase in
                    if newPhase == .background && settings.biometricLockEnabled {
                        authManager.lockIfEnabled(true)
                    }
                }
        }
    }
}

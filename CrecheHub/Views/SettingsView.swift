import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var webStore: WebTabStore
    @EnvironmentObject var authManager: BiometricAuthManager
    @EnvironmentObject var notificationManager: NotificationManager
    @EnvironmentObject var networkMonitor: NetworkMonitor
    @EnvironmentObject var firebaseManager: FirebaseManager

    @Environment(\.presentationMode) private var presentationMode

    @State private var safariItem: IdentifiableURL?
    @State private var showingShareSheet = false
    @State private var showingClearCacheAlert = false
    @State private var showingClearKeychainAlert = false
    @State private var cacheClearedNotice = false
    @State private var keychainClearedNotice = false

    let onOpenTab: (AppTab) -> Void
    let onOpenFixIDHelp: () -> Void

    private var appVersionString: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "Version \(version) (\(build))"
    }

    var body: some View {
        NavigationView {
            Form {
                portalSection
                remindersSection
                appearanceSection
                securityAndDataSection
                helpAndLegalSection
                aboutSection
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                    .font(.headline)
                }
            }
            .sheet(item: $safariItem) { item in
                SafariView(url: item.url)
                    .ignoresSafeArea()
            }
            .sheet(isPresented: $showingShareSheet) {
                ShareSheet(items: [
                    "Manage your child's creche day with CrecheHub:",
                    URL(string: "https://daycare.cagisys.com/")!
                ])
            }
            .alert("Clear Website Cache & Cookies?", isPresented: $showingClearCacheAlert) {
                Button("Clear Data", role: .destructive) {
                    webStore.clearWebsiteData {
                        cacheClearedNotice = true
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This signs you out of Parent and Staff portals and clears cached web pages. Your offline Daily Checklist and Emergency Card will not be deleted.")
            }
            .alert("Cache Cleared", isPresented: $cacheClearedNotice) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Website cache and portal sessions have been cleared.")
            }
            .alert("Remove Saved Keychain Logins?", isPresented: $showingClearKeychainAlert) {
                Button("Remove Saved Logins", role: .destructive) {
                    KeychainHelper.deleteAll()
                    HapticManager.success()
                    keychainClearedNotice = true
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes saved Parent and Staff quick sign-in credentials from your iPhone Keychain.")
            }
            .alert("Saved Logins Removed", isPresented: $keychainClearedNotice) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("All saved Keychain credentials have been deleted from this device.")
            }
        }
        .navigationViewStyle(.stack)
        .accentColor(CrecheTheme.lagoon)
    }

    private var portalSection: some View {
        Section(
            header: Text("Portal & Language"),
            footer: Text("Parent portal supports 6 South African languages. Changing language reloads the Parent login screen.")
        ) {
            Picker("Startup Tab", selection: Binding(
                get: { settings.defaultTab },
                set: { settings.defaultTab = $0 }
            )) {
                ForEach(AppTab.allCases) { tab in
                    Label(tab.title, systemImage: tab.systemImage).tag(tab)
                }
            }

            Picker("Parent Portal Language", selection: Binding(
                get: { settings.language },
                set: { newLang in
                    settings.language = newLang
                    webStore.applyLanguage(newLang)
                    HapticManager.selection()
                }
            )) {
                ForEach(CrecheLanguage.allCases) { lang in
                    Text(lang.displayName).tag(lang)
                }
            }
        }
    }

    private var remindersSection: some View {
        Section(
            header: Text("Push & Weekday Reminders"),
            footer: Text("Enable Firebase Push Notifications for instant messages from your creche, plus local weekday reminders for drop-off and pick-up.")
        ) {
            HStack {
                Label("CrecheHub Push Notifications", systemImage: "bell.badge.fill")
                Spacer()
                if firebaseManager.pushAuthorizationStatus == .authorized || firebaseManager.pushAuthorizationStatus == .provisional {
                    Text("Enabled")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.green)
                } else if firebaseManager.pushAuthorizationStatus == .denied {
                    Text("Disabled")
                        .font(.subheadline)
                        .foregroundColor(.orange)
                } else {
                    Button("Enable") {
                        HapticManager.lightImpact()
                        firebaseManager.requestPushAuthorization()
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(CrecheTheme.lagoon)
                }
            }

            Toggle(isOn: $settings.dropOffReminderEnabled) {
                Label("Morning Drop-Off Reminder", systemImage: "sunrise.fill")
            }
            .onChange(of: settings.dropOffReminderEnabled) { _ in syncNotifications() }

            if settings.dropOffReminderEnabled {
                DatePicker(
                    "Drop-Off Time",
                    selection: $settings.dropOffTime,
                    displayedComponents: .hourAndMinute
                )
                .onChange(of: settings.dropOffTime) { _ in syncNotifications() }
            }

            Toggle(isOn: $settings.pickUpReminderEnabled) {
                Label("Afternoon Pick-Up Reminder", systemImage: "sunset.fill")
            }
            .onChange(of: settings.pickUpReminderEnabled) { _ in syncNotifications() }

            if settings.pickUpReminderEnabled {
                DatePicker(
                    "Pick-Up Time",
                    selection: $settings.pickUpTime,
                    displayedComponents: .hourAndMinute
                )
                .onChange(of: settings.pickUpTime) { _ in syncNotifications() }
            }

            if notificationManager.authorizationStatus == .denied {
                Text("Notifications are currently disabled in iOS Settings for CrecheHub.")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        }
    }

    private var appearanceSection: some View {
        Section(header: Text("Appearance & Accessibility")) {
            Picker("Theme", selection: Binding(
                get: { settings.appearance },
                set: { settings.appearance = $0 }
            )) {
                ForEach(AppAppearance.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("Portal Text Size", systemImage: "textformat.size")
                    Spacer()
                    Text("\(Int((settings.webTextZoom * 100).rounded()))%")
                        .font(.subheadline.monospacedDigit())
                        .foregroundColor(.secondary)
                }
                Slider(value: $settings.webTextZoom, in: 0.85...1.30, step: 0.05) {
                    Text("Portal Text Size")
                }
                .onChange(of: settings.webTextZoom) { newZoom in
                    webStore.applyTextZoom(newZoom)
                }
            }

            Toggle(isOn: $settings.hapticsEnabled) {
                Label("Haptic Feedback", systemImage: "hand.tap.fill")
            }
        }
    }

    private var securityAndDataSection: some View {
        Section(
            header: Text("Privacy & Security"),
            footer: Text("Protect child attendance, fee statements, and personal POPIA records whenever you return to CrecheHub.")
        ) {
            Toggle(isOn: $settings.biometricLockEnabled) {
                Label("Lock App with \(authManager.biometryDisplayName)", systemImage: authManager.biometrySystemImage)
            }

            Button(role: .destructive) {
                showingClearKeychainAlert = true
            } label: {
                Label("Remove Saved Keychain Logins", systemImage: "key.fill")
            }

            Button(role: .destructive) {
                showingClearCacheAlert = true
            } label: {
                Label("Clear Website Cache & Cookies", systemImage: "trash")
            }
        }
    }

    private var helpAndLegalSection: some View {
        Section(header: Text("Support & Legal")) {
            Button {
                presentationMode.wrappedValue.dismiss()
                onOpenFixIDHelp()
            } label: {
                Label("SA ID Number Not Working?", systemImage: "person.text.rectangle")
                    .foregroundColor(.primary)
            }

            Button {
                presentationMode.wrappedValue.dismiss()
                onOpenTab(.apply)
            } label: {
                Label("Own a Creche? Start Free Trial", systemImage: "building.2")
                    .foregroundColor(.primary)
            }

            Button {
                if let url = URL(string: "https://daycare.cagisys.com/privacy.php") {
                    safariItem = IdentifiableURL(url: url)
                }
            } label: {
                Label("Privacy Policy (POPIA)", systemImage: "hand.raised.fill")
                    .foregroundColor(.primary)
            }

            Button {
                showingShareSheet = true
            } label: {
                Label("Share CrecheHub", systemImage: "square.and.arrow.up")
                    .foregroundColor(.primary)
            }
        }
    }

    private var aboutSection: some View {
        Section(header: Text("About CrecheHub")) {
            HStack {
                Text("App Version")
                Spacer()
                Text(appVersionString)
                    .foregroundColor(.secondary)
            }
            HStack {
                Text("Network Status")
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(networkMonitor.isConnected ? Color.green : Color.orange)
                        .frame(width: 8, height: 8)
                    Text(networkMonitor.connectionType)
                        .foregroundColor(.secondary)
                }
            }
            HStack {
                Text("Service Domain")
                Spacer()
                Text("daycare.cagisys.com")
                    .foregroundColor(.secondary)
            }
            HStack {
                Text("Firebase Push Token")
                Spacer()
                Text(firebaseManager.fcmToken != nil ? "Connected" : "Pending")
                    .foregroundColor(firebaseManager.fcmToken != nil ? .green : .secondary)
            }
        }
    }

    private func syncNotifications() {
        notificationManager.syncReminders(
            dropOffEnabled: settings.dropOffReminderEnabled,
            dropOffTime: settings.dropOffTime,
            pickUpEnabled: settings.pickUpReminderEnabled,
            pickUpTime: settings.pickUpTime
        )
    }
}

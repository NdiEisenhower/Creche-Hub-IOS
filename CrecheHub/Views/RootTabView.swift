import SwiftUI
import UIKit

enum ActiveScreenSurface: Equatable {
    case nativeLanding
    case nativeChecklist
    case webPortal
}

struct RootTabView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var networkMonitor: NetworkMonitor
    @EnvironmentObject var authManager: BiometricAuthManager
    @EnvironmentObject var webStore: WebTabStore
    @EnvironmentObject var checklistStore: ChecklistStore
    @EnvironmentObject var firebaseManager: FirebaseManager

    @State private var surface: ActiveScreenSurface = .nativeLanding
    @State private var loginRoleSheet: LoginRole?
    @State private var showingSettings: Bool = false
    @State private var showingDirectory: Bool = false
    @State private var showingShareSheet: Bool = false
    @State private var shareItems: [Any] = []
    @State private var previewFileItem: IdentifiableURL?
    @State private var didApplyStartupTab: Bool = false

    var body: some View {
        RootShellContent(
            controller: webStore.controller,
            surface: $surface,
            loginRoleSheet: $loginRoleSheet,
            showingSettings: $showingSettings,
            showingDirectory: $showingDirectory,
            showingShareSheet: $showingShareSheet,
            shareItems: $shareItems,
            isConnected: networkMonitor.isConnected,
            isLocked: authManager.isLocked,
            authManager: authManager,
            checklistStore: checklistStore,
            settings: settings,
            webStore: webStore
        )
        .onAppear {
            if !didApplyStartupTab {
                didApplyStartupTab = true
                switch settings.defaultTab {
                case .home:
                    surface = .nativeLanding
                case .checklist:
                    surface = .nativeChecklist
                case .parent:
                    surface = .nativeLanding
                    loginRoleSheet = .parent
                case .staff:
                    surface = .nativeLanding
                    loginRoleSheet = .staff
                case .apply:
                    surface = .webPortal
                    if let url = AppTab.apply.url(language: settings.language) {
                        webStore.load(url: url)
                    }
                }
            }
        }
        .onChange(of: webStore.downloadedFileURL) { fileURL in
            if let fileURL = fileURL {
                previewFileItem = IdentifiableURL(url: fileURL)
                webStore.downloadedFileURL = nil
            }
        }
        .onChange(of: firebaseManager.pendingDeepLinkURL) { deepURL in
            if let deepURL = deepURL {
                surface = .webPortal
                webStore.load(url: deepURL)
                firebaseManager.pendingDeepLinkURL = nil
            }
        }
        .onChange(of: surface) { newSurface in
            switch newSurface {
            case .nativeLanding:
                firebaseManager.logScreen("native_home")
            case .nativeChecklist:
                firebaseManager.logScreen("native_checklist")
            case .webPortal:
                firebaseManager.logScreen("web_portal")
            }
        }
        .onChange(of: webStore.controller.portalMode) { newMode in
            firebaseManager.syncRoleTopic(newMode)
        }
        .sheet(item: $loginRoleSheet) { role in
            NativeLoginView(
                role: role,
                onAuthenticated: { destinationURL in
                    surface = .webPortal
                    webStore.load(url: destinationURL)
                },
                onUseWebLogin: {
                    let targetTab: AppTab = (role == .parent) ? .parent : .staff
                    if let url = targetTab.url(language: settings.language) {
                        surface = .webPortal
                        webStore.load(url: url)
                    }
                },
                onOpenFixIDHelp: {
                    if let url = URL(string: "https://daycare.cagisys.com/portal/parent/fix_id_number.php") {
                        surface = .webPortal
                        webStore.load(url: url)
                    }
                }
            )
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(
                onOpenTab: { tab in
                    switch tab {
                    case .home:
                        if webStore.controller.portalMode == .guest {
                            surface = .nativeLanding
                        } else if let url = (webStore.controller.portalMode == .parent
                                             ? URL(string: "https://daycare.cagisys.com/portal/parent/home.php")
                                             : URL(string: "https://daycare.cagisys.com/portal/dashboard/dashboard.php")) {
                            surface = .webPortal
                            webStore.load(url: url)
                        }
                    case .checklist:
                        surface = .nativeChecklist
                    case .parent:
                        loginRoleSheet = .parent
                    case .staff:
                        loginRoleSheet = .staff
                    case .apply:
                        if let url = tab.url(language: settings.language) {
                            surface = .webPortal
                            webStore.load(url: url)
                        }
                    }
                },
                onOpenFixIDHelp: {
                    if let url = URL(string: "https://daycare.cagisys.com/portal/parent/fix_id_number.php") {
                        surface = .webPortal
                        webStore.load(url: url)
                    }
                }
            )
        }
        .sheet(isPresented: $showingDirectory) {
            PortalDirectorySheet(
                mode: webStore.controller.portalMode,
                onSelectURL: { url in
                    surface = .webPortal
                    webStore.load(url: url)
                },
                onOpenChecklist: {
                    surface = .nativeChecklist
                },
                onOpenSettings: {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        showingSettings = true
                    }
                },
                onOpenWebMenu: {
                    surface = .webPortal
                    webStore.controller.triggerWebMoreSheet()
                }
            )
        }
        .sheet(isPresented: $showingShareSheet) {
            ShareSheet(items: shareItems)
        }
        .sheet(item: $previewFileItem) { item in
            QuickLookPreview(url: item.url)
                .ignoresSafeArea()
        }
        .sheet(item: Binding(
            get: { webStore.externalSafariURL.map { IdentifiableURL(url: $0) } },
            set: { if $0 == nil { webStore.externalSafariURL = nil } }
        )) { item in
            SafariView(url: item.url)
                .ignoresSafeArea()
        }
    }
}

private struct RootShellContent: View {
    @ObservedObject var controller: WebPageController
    @Binding var surface: ActiveScreenSurface
    @Binding var loginRoleSheet: LoginRole?
    @Binding var showingSettings: Bool
    @Binding var showingDirectory: Bool
    @Binding var showingShareSheet: Bool
    @Binding var shareItems: [Any]

    let isConnected: Bool
    let isLocked: Bool
    let authManager: BiometricAuthManager
    let checklistStore: ChecklistStore
    let settings: AppSettings
    let webStore: WebTabStore

    private var activeNavItem: BottomNavAction {
        if surface == .nativeLanding {
            return .guestHome
        }
        return BottomNavAction.activeItem(
            for: controller.currentURL,
            mode: controller.portalMode,
            showingChecklist: surface == .nativeChecklist
        )
    }

    private var bottomItems: [BottomNavAction] {
        BottomNavAction.items(for: controller.portalMode)
    }

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                AdaptiveTopActionBar(
                    controller: controller,
                    surface: surface,
                    isConnected: isConnected,
                    onExitNativeOverlay: {
                        HapticManager.lightImpact()
                        surface = controller.portalMode == .guest ? .nativeLanding : .webPortal
                    },
                    onOpenChecklist: {
                        HapticManager.lightImpact()
                        surface = .nativeChecklist
                    },
                    onOpenNotifications: {
                        HapticManager.lightImpact()
                        surface = .webPortal
                        controller.triggerWebNotificationsDrawer()
                    },
                    onOpenCall: {
                        HapticManager.lightImpact()
                        surface = .webPortal
                        controller.triggerWebCallPicker()
                    },
                    onShare: presentShare,
                    onOpenSettings: {
                        HapticManager.lightImpact()
                        showingSettings = true
                    }
                )

                ZStack {
                    CrecheWebView(controller: controller)
                        .opacity(surface == .webPortal ? 1 : 0)
                        .allowsHitTesting(surface == .webPortal)

                    if surface == .webPortal, let errorMessage = controller.loadErrorMessage {
                        OfflinePlaceholderView(
                            title: isConnected ? "Unable to Load Page" : "You're Offline",
                            message: isConnected
                                ? errorMessage
                                : "Connect to Wi-Fi or mobile data to access CrecheHub portals. Your Daily Checklist and Emergency Card remain available offline.",
                            onRetry: {
                                HapticManager.lightImpact()
                                controller.reload()
                            },
                            onOpenChecklist: {
                                HapticManager.selection()
                                surface = .nativeChecklist
                            }
                        )
                    }

                    if surface == .nativeLanding {
                        NativeLandingView(
                            onOpenLogin: { role in
                                loginRoleSheet = role
                            },
                            onOpenChecklist: {
                                HapticManager.selection()
                                surface = .nativeChecklist
                            },
                            onOpenApply: {
                                HapticManager.selection()
                                if let url = AppTab.apply.url(language: settings.language) {
                                    surface = .webPortal
                                    controller.load(url: url)
                                }
                            },
                            onOpenFixIDHelp: {
                                if let url = URL(string: "https://daycare.cagisys.com/portal/parent/fix_id_number.php") {
                                    surface = .webPortal
                                    controller.load(url: url)
                                }
                            },
                            onOpenSettings: {
                                HapticManager.lightImpact()
                                showingSettings = true
                            }
                        )
                    }

                    if surface == .nativeChecklist {
                        ChecklistView(onOpenSettings: {
                            showingSettings = true
                        })
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                AdaptiveBottomNavigationBar(
                    items: bottomItems,
                    activeItem: activeNavItem,
                    accentColor: controller.portalMode == .staff ? CrecheTheme.tide : CrecheTheme.lagoon,
                    reportsBadge: controller.portalMode == .staff ? controller.reportsBadge : nil,
                    onSelect: handleBottomAction
                )
            }
            .background(Color(UIColor.systemBackground))
            .onChange(of: controller.portalMode) { newMode in
                if newMode == .guest, let path = controller.currentURL?.path.lowercased(), path.contains("logout.php") {
                    surface = .nativeLanding
                }
            }

            if isLocked {
                LockScreenView(authManager: authManager)
                    .transition(.opacity)
                    .zIndex(10)
            }
        }
    }

    private func handleBottomAction(_ action: BottomNavAction) {
        HapticManager.selection()
        switch action {
        case .guestHome:
            surface = .nativeLanding
        case .guestParent:
            loginRoleSheet = .parent
        case .guestStaff:
            loginRoleSheet = .staff
        case .nativeChecklist:
            surface = .nativeChecklist
        case .parentMore, .staffMore:
            showingDirectory = true
        default:
            surface = .webPortal
            if let url = action.destinationURL(language: settings.language) {
                controller.load(url: url)
            }
        }
    }

    private func presentShare() {
        HapticManager.lightImpact()
        if surface == .nativeChecklist {
            let summary = "CrecheHub Daily Checklist (\(checklistStore.completedCount)/\(checklistStore.items.count) ready)"
            shareItems = [summary, URL(string: "https://daycare.cagisys.com/")!]
        } else if surface == .webPortal, let url = controller.currentURL {
            shareItems = [url]
        } else {
            shareItems = ["CrecheHub — Parent & Staff Creche Portal", URL(string: "https://daycare.cagisys.com/")!]
        }
        showingShareSheet = true
    }
}

private struct AdaptiveTopActionBar: View {
    @ObservedObject var controller: WebPageController
    let surface: ActiveScreenSurface
    let isConnected: Bool
    let onExitNativeOverlay: () -> Void
    let onOpenChecklist: () -> Void
    let onOpenNotifications: () -> Void
    let onOpenCall: () -> Void
    let onShare: () -> Void
    let onOpenSettings: () -> Void

    private var barGradient: LinearGradient {
        controller.portalMode == .staff ? CrecheTheme.staffHeaderGradient : CrecheTheme.headerGradient
    }

    private var displayTitle: String {
        switch surface {
        case .nativeLanding: return "CrecheHub"
        case .nativeChecklist: return "Daily Checklist"
        case .webPortal: return controller.pageTitle
        }
    }

    private var displaySubtitle: String? {
        if !isConnected { return "Offline mode" }
        switch surface {
        case .nativeLanding:
            return "Parent & Staff Hub"
        case .nativeChecklist:
            return "Offline Ready Toolkit"
        case .webPortal:
            if let user = controller.portalUserName, let badge = controller.portalMode.badgeLabel {
                return "\(user) • \(badge)"
            }
            return controller.portalMode.badgeLabel
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 7) {
                if surface == .nativeChecklist && controller.portalMode != .guest {
                    Button(action: onExitNativeOverlay) {
                        Image(systemName: "chevron.backward")
                            .font(.system(size: 16, weight: .semibold))
                            .frame(width: 34, height: 34)
                            .background(Color.white.opacity(0.16))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Back to portal")
                } else if surface == .webPortal && controller.canGoBack {
                    Button {
                        HapticManager.lightImpact()
                        controller.goBack()
                    } label: {
                        Image(systemName: "chevron.backward")
                            .font(.system(size: 16, weight: .semibold))
                            .frame(width: 34, height: 34)
                            .background(Color.white.opacity(0.16))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Go back")
                } else {
                    Image("Logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 30, height: 30)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(Color.white.opacity(0.35), lineWidth: 1)
                        )
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(displayTitle)
                        .font(.headline)
                        .lineLimit(1)

                    if let subtitle = displaySubtitle {
                        Text(subtitle)
                            .font(.caption2.weight(isConnected ? .regular : .semibold))
                            .foregroundColor(isConnected ? .white.opacity(0.84) : CrecheTheme.sun)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 4)

                if surface == .webPortal && controller.portalMode == .parent {
                    Button(action: onOpenNotifications) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "bell.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .frame(width: 34, height: 34)

                            if let badge = controller.unreadNotificationBadge {
                                Text(badge)
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(Color.red)
                                    .clipShape(Capsule())
                                    .offset(x: 3, y: 1)
                            }
                        }
                    }
                    .accessibilityLabel("Notifications")
                } else if surface == .webPortal && controller.portalMode == .staff {
                    Button(action: onOpenCall) {
                        Image(systemName: "phone.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel("Call parent or staff")
                }

                if surface == .webPortal && controller.portalMode != .guest {
                    Button(action: onOpenChecklist) {
                        Image(systemName: "checklist")
                            .font(.system(size: 15, weight: .semibold))
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel("Daily Checklist")
                }

                if surface == .webPortal {
                    Button {
                        HapticManager.lightImpact()
                        if controller.isLoading {
                            controller.webView.stopLoading()
                        } else {
                            controller.reload()
                        }
                    } label: {
                        Image(systemName: controller.isLoading ? "xmark" : "arrow.clockwise")
                            .font(.system(size: 14, weight: .semibold))
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel(controller.isLoading ? "Stop loading" : "Reload page")
                }

                Button(action: onShare) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 32, height: 32)
                }
                .accessibilityLabel("Share")

                Button(action: onOpenSettings) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 34, height: 34)
                        .background(Color.white.opacity(0.18))
                        .clipShape(Circle())
                }
                .accessibilityLabel("Settings")
            }
            .foregroundColor(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(barGradient.ignoresSafeArea(edges: .top))

            if surface == .webPortal && controller.isLoading && controller.estimatedProgress < 1.0 {
                GeometryReader { geo in
                    Rectangle()
                        .fill(CrecheTheme.sun)
                        .frame(width: geo.size.width * CGFloat(max(0.08, controller.estimatedProgress)), height: 2.5)
                        .animation(.easeOut(duration: 0.2), value: controller.estimatedProgress)
                }
                .frame(height: 2.5)
                .background(CrecheTheme.lagoonDeep.opacity(0.2))
            }
        }
    }
}

private struct AdaptiveBottomNavigationBar: View {
    let items: [BottomNavAction]
    let activeItem: BottomNavAction
    let accentColor: Color
    let reportsBadge: String?
    let onSelect: (BottomNavAction) -> Void

    var body: some View {
        VStack(spacing: 0) {
            Divider()

            HStack(spacing: 4) {
                ForEach(items) { item in
                    let isSelected = (item == activeItem)
                    Button {
                        onSelect(item)
                    } label: {
                        VStack(spacing: 4) {
                            ZStack(alignment: .topTrailing) {
                                Image(systemName: item.systemImage)
                                    .font(.system(size: 19, weight: isSelected ? .semibold : .regular))
                                    .frame(height: 22)

                                if item == .staffReports, let badge = reportsBadge {
                                    Text(badge)
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(.black)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(CrecheTheme.sun)
                                        .clipShape(Capsule())
                                        .offset(x: 13, y: -5)
                                }
                            }

                            Text(item.title)
                                .font(.system(size: 10, weight: isSelected ? .semibold : .medium))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(isSelected ? accentColor.opacity(0.14) : Color.clear)
                        )
                        .foregroundColor(isSelected ? accentColor : .secondary)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(item.title)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 5)
            .padding(.bottom, 4)
            .background(
                Color(UIColor.systemBackground)
                    .opacity(0.96)
                    .ignoresSafeArea(edges: .bottom)
            )
        }
    }
}

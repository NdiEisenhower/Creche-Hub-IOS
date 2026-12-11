import SwiftUI
import UIKit

struct NativeLandingView: View {
    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var checklistStore: ChecklistStore
    @EnvironmentObject var networkMonitor: NetworkMonitor

    @State private var selectedRole: LoginRole = .parent

    let onOpenLogin: (LoginRole) -> Void
    let onOpenChecklist: () -> Void
    let onOpenApply: () -> Void
    let onOpenFixIDHelp: () -> Void
    let onOpenSettings: () -> Void

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<18: return "Good afternoon"
        default: return "Good evening"
        }
    }

    private var heroGradient: LinearGradient {
        selectedRole == .staff ? CrecheTheme.staffHeaderGradient : CrecheTheme.headerGradient
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                heroCard

                languageStrip

                nativeToolsSection

                crecheOwnerCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 26)
        }
        .background(Color(UIColor.systemGroupedBackground))
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Segmented Parent / Staff Switcher
            HStack(spacing: 4) {
                ForEach(LoginRole.allCases) { role in
                    let isSelected = (selectedRole == role)
                    Button {
                        HapticManager.selection()
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            selectedRole = role
                        }
                    } label: {
                        Text(role.title)
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(isSelected ? Color.white : Color.clear)
                            .foregroundColor(isSelected ? (role == .staff ? CrecheTheme.tide : CrecheTheme.lagoonDeep) : .white.opacity(0.9))
                            .cornerRadius(999)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(Color.white.opacity(0.18))
            .cornerRadius(999)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(greeting)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(CrecheTheme.sun)
                    Spacer()
                    Label(
                        networkMonitor.isConnected ? networkMonitor.connectionType : "Offline",
                        systemImage: networkMonitor.isConnected ? "wifi" : "wifi.slash"
                    )
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.16))
                    .foregroundColor(.white)
                    .cornerRadius(999)
                }

                Text(selectedRole == .parent
                     ? "Your child's day, in your pocket"
                     : "Ready for today's class?")
                    .font(.title2.weight(.bold))
                    .foregroundColor(.white)

                Text(selectedRole == .parent
                     ? "View fees, daily check-ins, report cards, photos, and let the creche know when your little one is off sick."
                     : "Check children in and out, complete daily report cards, manage registers, and run your creche smoothly.")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 10) {
                Button {
                    HapticManager.mediumImpact()
                    onOpenLogin(selectedRole)
                } label: {
                    HStack {
                        Image(systemName: KeychainHelper.hasSavedCredentials(for: selectedRole) ? "faceid" : "lock.open.fill")
                        Text(selectedRole == .parent ? "Log in as a Parent" : "Log in as Staff")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.white)
                    .foregroundColor(selectedRole == .staff ? CrecheTheme.tide : CrecheTheme.lagoonDeep)
                    .cornerRadius(14)
                }

                if selectedRole == .parent {
                    HStack(spacing: 4) {
                        Text("Use your SA ID & cellphone.")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.82))
                        Button("ID not working?") {
                            HapticManager.lightImpact()
                            onOpenFixIDHelp()
                        }
                        .font(.caption.weight(.bold))
                        .foregroundColor(CrecheTheme.sun)
                    }
                } else {
                    Text("For teachers & creche administrators. Sign in with your Staff ID and PIN.")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.82))
                }
            }
        }
        .padding(18)
        .background(heroGradient)
        .cornerRadius(22)
        .shadow(color: (selectedRole == .staff ? CrecheTheme.tide : CrecheTheme.lagoon).opacity(0.25), radius: 12, y: 5)
    }

    private var languageStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Portal Language")
                .font(.caption.weight(.bold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 4)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(CrecheLanguage.allCases) { lang in
                        let isSelected = (settings.language == lang)
                        Button {
                            HapticManager.selection()
                            settings.language = lang
                        } label: {
                            Text(lang.displayName)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(isSelected ? CrecheTheme.lagoon : Color(UIColor.secondarySystemGroupedBackground))
                                .foregroundColor(isSelected ? .white : .primary)
                                .cornerRadius(999)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var nativeToolsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Built-In iOS Tools (Works Offline)")
                .font(.caption.weight(.bold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 4)

            HStack(spacing: 12) {
                Button(action: onOpenChecklist) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: "checklist")
                                .font(.title3.weight(.semibold))
                                .foregroundColor(CrecheTheme.lagoon)
                            Spacer()
                            Text("\(Int((checklistStore.progress * 100).rounded()))%")
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(CrecheTheme.lagoon.opacity(0.14))
                                .foregroundColor(CrecheTheme.lagoonDeep)
                                .cornerRadius(999)
                        }
                        Text("Morning Bag Checklist")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.primary)
                            .multilineTextAlignment(.leading)
                        Text("\(checklistStore.completedCount)/\(checklistStore.items.count) packed for creche")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(16)
                }
                .buttonStyle(.plain)

                Button(action: onOpenSettings) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: "bell.badge.fill")
                                .font(.title3.weight(.semibold))
                                .foregroundColor(.orange)
                            Spacer()
                            Text((settings.dropOffReminderEnabled || settings.pickUpReminderEnabled) ? "ON" : "OFF")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.orange.opacity(0.15))
                                .foregroundColor(.orange)
                                .cornerRadius(999)
                        }
                        Text("Reminders & App Lock")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.primary)
                            .multilineTextAlignment(.leading)
                        Text("Drop-off alerts & Face ID")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(16)
                }
                .buttonStyle(.plain)
            }

            if !checklistStore.emergencyCard.isEmpty {
                Button(action: onOpenChecklist) {
                    HStack(spacing: 12) {
                        Image(systemName: "heart.text.square.fill")
                            .font(.title2)
                            .foregroundColor(.red)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(checklistStore.emergencyCard.childName.isEmpty
                                 ? "Emergency Card Ready"
                                 : "\(checklistStore.emergencyCard.childName) • Emergency Card")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.primary)
                            Text(checklistStore.emergencyCard.crecheName.isEmpty
                                 ? "Tap to view contacts & allergy notes offline"
                                 : checklistStore.emergencyCard.crecheName)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(.secondary)
                    }
                    .padding(14)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(16)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var crecheOwnerCard: some View {
        Button(action: onOpenApply) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(CrecheTheme.tide.opacity(0.14))
                        .frame(width: 44, height: 44)
                    Image(systemName: "building.2.fill")
                        .font(.title3)
                        .foregroundColor(CrecheTheme.tide)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Own a creche or daycare?")
                        .font(.subheadline.weight(.bold))
                        .foregroundColor(.primary)
                    Text("Start your free CrecheHub trial in minutes")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: "arrow.right.circle.fill")
                    .font(.title3)
                    .foregroundColor(CrecheTheme.lagoon)
            }
            .padding(14)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(16)
        }
        .buttonStyle(.plain)
    }
}

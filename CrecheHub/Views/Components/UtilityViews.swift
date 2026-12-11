import SwiftUI
import SafariServices
import UIKit

enum CrecheTheme {
    static let lagoon = Color(red: 10/255, green: 165/255, blue: 194/255)      // #0AA5C2
    static let lagoonBright = Color(red: 34/255, green: 211/255, blue: 238/255) // #22D3EE
    static let lagoonDeep = Color(red: 14/255, green: 124/255, blue: 150/255)  // #0E7C96
    static let tide = Color(red: 11/255, green: 74/255, blue: 87/255)          // #0B4A57
    static let sun = Color(red: 255/255, green: 200/255, blue: 87/255)         // #FFC857
    static let mist = Color(red: 236/255, green: 251/255, blue: 254/255)       // #ECFBFE

    static var headerGradient: LinearGradient {
        LinearGradient(
            colors: [lagoon, lagoonDeep],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var staffHeaderGradient: LinearGradient {
        LinearGradient(
            colors: [tide, Color(red: 14/255, green: 107/255, blue: 124/255)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

struct IdentifiableURL: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = UIColor(red: 10/255, green: 165/255, blue: 194/255, alpha: 1)
        return controller
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

struct OfflinePlaceholderView: View {
    let title: String
    let message: String
    let onRetry: () -> Void
    let onOpenChecklist: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(CrecheTheme.lagoon.opacity(0.14))
                    .frame(width: 88, height: 88)
                Image(systemName: "wifi.slash")
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundColor(CrecheTheme.lagoon)
            }

            VStack(spacing: 8) {
                Text(title)
                    .font(.title3.weight(.bold))
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }

            VStack(spacing: 12) {
                Button(action: onRetry) {
                    Label("Try Again", systemImage: "arrow.clockwise")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(CrecheTheme.lagoon)
                        .foregroundColor(.white)
                        .cornerRadius(14)
                }

                Button(action: onOpenChecklist) {
                    Label("Open Offline Daily Checklist", systemImage: "checklist")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(CrecheTheme.lagoon.opacity(0.12))
                        .foregroundColor(CrecheTheme.lagoonDeep)
                        .cornerRadius(14)
                }
            }
            .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(UIColor.systemGroupedBackground))
    }
}

struct LockScreenView: View {
    @ObservedObject var authManager: BiometricAuthManager

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [CrecheTheme.tide, CrecheTheme.lagoonDeep],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 24) {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 86, height: 86)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: .black.opacity(0.25), radius: 14, y: 6)

                VStack(spacing: 6) {
                    Text("CrecheHub Locked")
                        .font(.title2.weight(.bold))
                        .foregroundColor(.white)

                    Text("Authenticate to access child attendance, fees, and creche records.")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }

                if let error = authManager.lastError {
                    Text(error)
                        .font(.footnote)
                        .foregroundColor(CrecheTheme.sun)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                }

                Button {
                    authManager.authenticate()
                } label: {
                    Label("Unlock with \(authManager.biometryDisplayName)", systemImage: authManager.biometrySystemImage)
                        .font(.headline)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 14)
                        .background(Color.white)
                        .foregroundColor(CrecheTheme.tide)
                        .cornerRadius(16)
                }
                .padding(.top, 6)
            }
        }
        .onAppear {
            authManager.authenticate()
        }
    }
}

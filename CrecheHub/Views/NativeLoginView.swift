import SwiftUI
import UIKit
import LocalAuthentication

struct NativeLoginView: View {
    let role: LoginRole
    let onAuthenticated: (URL) -> Void
    let onUseWebLogin: () -> Void
    let onOpenFixIDHelp: () -> Void

    @EnvironmentObject var settings: AppSettings
    @EnvironmentObject var authManager: BiometricAuthManager
    @EnvironmentObject var firebaseManager: FirebaseManager
    @Environment(\.presentationMode) private var presentationMode

    @State private var identifier: String = ""
    @State private var secret: String = ""
    @State private var rememberMe: Bool = true
    @State private var saveToKeychain: Bool = true
    @State private var isSubmitting: Bool = false
    @State private var errorMessage: String?
    @State private var hasSaved: Bool = false

    private var headerGradient: LinearGradient {
        role == .staff ? CrecheTheme.staffHeaderGradient : CrecheTheme.headerGradient
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    headerBanner

                    if hasSaved {
                        biometricQuickSignInButton
                    }

                    VStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(role == .parent ? "SA ID Number" : "Staff ID / Cellphone")
                                .font(.caption.weight(.bold))
                                .foregroundColor(.secondary)
                            TextField(
                                role == .parent ? "e.g. 9001015009087" : "Enter your Staff ID",
                                text: $identifier
                            )
                            .keyboardType(role == .parent ? .numberPad : .default)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                            .padding(13)
                            .background(Color(UIColor.secondarySystemGroupedBackground))
                            .cornerRadius(12)
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text(role == .parent ? "Cellphone Number" : "Staff PIN")
                                .font(.caption.weight(.bold))
                                .foregroundColor(.secondary)

                            if role == .parent {
                                TextField("e.g. 082 123 4567", text: $secret)
                                    .keyboardType(.phonePad)
                                    .autocapitalization(.none)
                                    .disableAutocorrection(true)
                                    .padding(13)
                                    .background(Color(UIColor.secondarySystemGroupedBackground))
                                    .cornerRadius(12)
                            } else {
                                SecureField("Enter your PIN", text: $secret)
                                    .keyboardType(.numberPad)
                                    .padding(13)
                                    .background(Color(UIColor.secondarySystemGroupedBackground))
                                    .cornerRadius(12)
                            }
                        }

                        if role == .parent {
                            Toggle("Keep me logged in for 30 days", isOn: $rememberMe)
                                .font(.subheadline)
                                .padding(.top, 2)
                        }

                        Toggle("Save securely in iOS Keychain (\(authManager.biometryDisplayName))", isOn: $saveToKeychain)
                            .font(.subheadline)

                        if let errorMessage = errorMessage {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.red)
                                Text(errorMessage)
                                    .font(.footnote)
                                    .foregroundColor(.red)
                                Spacer()
                            }
                            .padding(12)
                            .background(Color.red.opacity(0.1))
                            .cornerRadius(12)
                        }

                        Button(action: submitLogin) {
                            HStack(spacing: 8) {
                                if isSubmitting {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                } else {
                                    Image(systemName: "arrow.right.circle.fill")
                                }
                                Text(isSubmitting ? "Signing In..." : "Sign In")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(isFormValid && !isSubmitting
                                        ? (role == .staff ? CrecheTheme.tide : CrecheTheme.lagoon)
                                        : Color.gray.opacity(0.35))
                            .foregroundColor(.white)
                            .cornerRadius(14)
                        }
                        .disabled(!isFormValid || isSubmitting)
                        .padding(.top, 4)
                    }
                    .padding(18)
                    .background(Color(UIColor.systemBackground))
                    .cornerRadius(18)

                    VStack(spacing: 12) {
                        if role == .parent {
                            Button("SA ID number not working? Fix it here") {
                                presentationMode.wrappedValue.dismiss()
                                onOpenFixIDHelp()
                            }
                            .font(.footnote.weight(.semibold))
                            .foregroundColor(CrecheTheme.lagoon)
                        }

                        Button("Prefer the standard web login screen?") {
                            presentationMode.wrappedValue.dismiss()
                            onUseWebLogin()
                        }
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    }
                }
                .padding(16)
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle(role == .parent ? "Parent Sign In" : "Staff Sign In")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
            .onAppear {
                hasSaved = KeychainHelper.hasSavedCredentials(for: role)
            }
        }
        .navigationViewStyle(.stack)
        .accentColor(role == .staff ? CrecheTheme.tide : CrecheTheme.lagoon)
    }

    private var isFormValid: Bool {
        !identifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !secret.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var headerBanner: some View {
        HStack(spacing: 14) {
            Image("Logo")
                .resizable()
                .scaledToFit()
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.white.opacity(0.35), lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(role == .parent ? "CrecheHub Parent Portal" : "CrecheHub Staff Portal")
                    .font(.headline)
                    .foregroundColor(.white)
                Text(role == .parent
                     ? "Direct native sign-in • \(settings.language.displayName)"
                     : "For teachers, drivers & creche admins")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.86))
            }
            Spacer()
        }
        .padding(16)
        .background(headerGradient)
        .cornerRadius(18)
    }

    private var biometricQuickSignInButton: some View {
        Button(action: signInWithSavedKeychain) {
            HStack(spacing: 10) {
                Image(systemName: authManager.biometrySystemImage)
                    .font(.title3.weight(.semibold))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Quick Sign In with \(authManager.biometryDisplayName)")
                        .font(.subheadline.weight(.bold))
                    Text("Use your saved \(role.title.lowercased()) credentials")
                        .font(.caption)
                        .opacity(0.85)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
            }
            .padding(14)
            .background((role == .staff ? CrecheTheme.tide : CrecheTheme.lagoon).opacity(0.14))
            .foregroundColor(role == .staff ? CrecheTheme.tide : CrecheTheme.lagoonDeep)
            .cornerRadius(14)
        }
        .disabled(isSubmitting)
    }

    private func signInWithSavedKeychain() {
        let context = LAContext()
        var authError: NSError?

        let performSavedLogin = {
            guard let saved = KeychainHelper.load(for: role) else { return }
            identifier = saved.identifier
            secret = saved.secret
            submitLogin()
        }

        if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &authError) {
            context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: "Sign in to CrecheHub \(role.title) Portal"
            ) { success, _ in
                DispatchQueue.main.async {
                    if success {
                        performSavedLogin()
                    }
                }
            }
        } else {
            performSavedLogin()
        }
    }

    private func submitLogin() {
        errorMessage = nil
        isSubmitting = true
        HapticManager.lightImpact()

        NativeAuthService.login(
            role: role,
            identifier: identifier,
            secret: secret,
            remember: rememberMe,
            language: settings.language
        ) { result in
            isSubmitting = false
            switch result {
            case .success(let destinationURL):
                if saveToKeychain {
                    KeychainHelper.save(
                        SavedCredentials(identifier: identifier, secret: secret),
                        for: role
                    )
                }
                HapticManager.success()
                firebaseManager.logLogin(role: role, method: saveToKeychain ? "native_keychain" : "native")
                presentationMode.wrappedValue.dismiss()
                onAuthenticated(destinationURL)

            case .failure(let error):
                HapticManager.warning()
                errorMessage = error.localizedDescription
            }
        }
    }
}

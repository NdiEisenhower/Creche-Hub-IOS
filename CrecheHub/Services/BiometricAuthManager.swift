import Foundation
import LocalAuthentication
import Combine

final class BiometricAuthManager: ObservableObject {
    @Published var isLocked: Bool = false
    @Published var lastError: String?

    var biometryDisplayName: String {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return "Device Passcode"
        }
        switch context.biometryType {
        case .faceID:
            return "Face ID"
        case .touchID:
            return "Touch ID"
        default:
            return "Device Passcode"
        }
    }

    var biometrySystemImage: String {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return "lock.fill"
        }
        switch context.biometryType {
        case .faceID:
            return "faceid"
        case .touchID:
            return "touchid"
        default:
            return "lock.fill"
        }
    }

    func lockIfEnabled(_ enabled: Bool) {
        if enabled {
            isLocked = true
        } else {
            isLocked = false
        }
    }

    func authenticate(reason: String = "Unlock CrecheHub to view your child and creche records.") {
        let context = LAContext()
        var error: NSError?

        if context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) {
            context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { [weak self] success, authError in
                DispatchQueue.main.async {
                    if success {
                        self?.isLocked = false
                        self?.lastError = nil
                        HapticManager.success()
                    } else {
                        self?.lastError = authError?.localizedDescription ?? "Authentication cancelled."
                        HapticManager.warning()
                    }
                }
            }
        } else {
            DispatchQueue.main.async {
                self.isLocked = false
                self.lastError = nil
            }
        }
    }
}

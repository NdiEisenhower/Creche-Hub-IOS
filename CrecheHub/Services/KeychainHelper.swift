import Foundation
import Security

enum LoginRole: String, CaseIterable, Identifiable {
    case parent
    case staff

    var id: String { rawValue }

    var title: String {
        switch self {
        case .parent: return "Parent"
        case .staff: return "Staff"
        }
    }
}

struct SavedCredentials: Codable, Equatable {
    let identifier: String
    let secret: String
}

enum KeychainHelper {
    private static let service = "com.cagisys.crechehub.credentials"

    static func save(_ credentials: SavedCredentials, for role: LoginRole) {
        guard let data = try? JSONEncoder().encode(credentials) else { return }
        delete(for: role)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: role.rawValue,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    static func load(for role: LoginRole) -> SavedCredentials? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: role.rawValue,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else {
            return nil
        }
        return try? JSONDecoder().decode(SavedCredentials.self, from: data)
    }

    static func hasSavedCredentials(for role: LoginRole) -> Bool {
        load(for: role) != nil
    }

    static func delete(for role: LoginRole) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: role.rawValue
        ]
        SecItemDelete(query as CFDictionary)
    }

    static func deleteAll() {
        for role in LoginRole.allCases {
            delete(for: role)
        }
    }
}

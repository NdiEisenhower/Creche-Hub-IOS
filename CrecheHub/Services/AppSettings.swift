import SwiftUI
import Combine

final class AppSettings: ObservableObject {
    @Published var defaultTabRaw: String {
        didSet { UserDefaults.standard.set(defaultTabRaw, forKey: Keys.defaultTab) }
    }

    @Published var languageRaw: String {
        didSet { UserDefaults.standard.set(languageRaw, forKey: Keys.language) }
    }

    @Published var appearanceRaw: String {
        didSet { UserDefaults.standard.set(appearanceRaw, forKey: Keys.appearance) }
    }

    @Published var hapticsEnabled: Bool {
        didSet { UserDefaults.standard.set(hapticsEnabled, forKey: Keys.hapticsEnabled) }
    }

    @Published var biometricLockEnabled: Bool {
        didSet { UserDefaults.standard.set(biometricLockEnabled, forKey: Keys.biometricLockEnabled) }
    }

    @Published var webTextZoom: Double {
        didSet { UserDefaults.standard.set(webTextZoom, forKey: Keys.webTextZoom) }
    }

    @Published var dropOffReminderEnabled: Bool {
        didSet { UserDefaults.standard.set(dropOffReminderEnabled, forKey: Keys.dropOffReminderEnabled) }
    }

    @Published var dropOffTime: Date {
        didSet { UserDefaults.standard.set(dropOffTime.timeIntervalSince1970, forKey: Keys.dropOffTime) }
    }

    @Published var pickUpReminderEnabled: Bool {
        didSet { UserDefaults.standard.set(pickUpReminderEnabled, forKey: Keys.pickUpReminderEnabled) }
    }

    @Published var pickUpTime: Date {
        didSet { UserDefaults.standard.set(pickUpTime.timeIntervalSince1970, forKey: Keys.pickUpTime) }
    }

    private enum Keys {
        static let defaultTab = "crechehub.defaultTab"
        static let language = "crechehub.language"
        static let appearance = "crechehub.appearance"
        static let hapticsEnabled = "crechehub.hapticsEnabled"
        static let biometricLockEnabled = "crechehub.biometricLockEnabled"
        static let webTextZoom = "crechehub.webTextZoom"
        static let dropOffReminderEnabled = "crechehub.dropOffReminderEnabled"
        static let dropOffTime = "crechehub.dropOffTime"
        static let pickUpReminderEnabled = "crechehub.pickUpReminderEnabled"
        static let pickUpTime = "crechehub.pickUpTime"
    }

    var defaultTab: AppTab {
        get { AppTab(rawValue: defaultTabRaw) ?? .home }
        set { defaultTabRaw = newValue.rawValue }
    }

    var language: CrecheLanguage {
        get { CrecheLanguage(rawValue: languageRaw) ?? .en }
        set { languageRaw = newValue.rawValue }
    }

    var appearance: AppAppearance {
        get { AppAppearance(rawValue: appearanceRaw) ?? .system }
        set { appearanceRaw = newValue.rawValue }
    }

    var colorScheme: ColorScheme? {
        switch appearance {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    init() {
        let defaults = UserDefaults.standard
        self.defaultTabRaw = defaults.string(forKey: Keys.defaultTab) ?? AppTab.home.rawValue
        self.languageRaw = defaults.string(forKey: Keys.language) ?? CrecheLanguage.en.rawValue
        self.appearanceRaw = defaults.string(forKey: Keys.appearance) ?? AppAppearance.system.rawValue
        self.hapticsEnabled = defaults.object(forKey: Keys.hapticsEnabled) as? Bool ?? true
        self.biometricLockEnabled = defaults.bool(forKey: Keys.biometricLockEnabled)
        let savedZoom = defaults.double(forKey: Keys.webTextZoom)
        self.webTextZoom = savedZoom >= 0.85 && savedZoom <= 1.30 ? savedZoom : 1.0
        self.dropOffReminderEnabled = defaults.bool(forKey: Keys.dropOffReminderEnabled)
        self.pickUpReminderEnabled = defaults.bool(forKey: Keys.pickUpReminderEnabled)

        if let savedDropOff = defaults.object(forKey: Keys.dropOffTime) as? Double {
            self.dropOffTime = Date(timeIntervalSince1970: savedDropOff)
        } else {
            self.dropOffTime = Self.defaultDate(hour: 7, minute: 15)
        }

        if let savedPickUp = defaults.object(forKey: Keys.pickUpTime) as? Double {
            self.pickUpTime = Date(timeIntervalSince1970: savedPickUp)
        } else {
            self.pickUpTime = Self.defaultDate(hour: 16, minute: 30)
        }
    }

    private static func defaultDate(hour: Int, minute: Int) -> Date {
        var comps = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        comps.hour = hour
        comps.minute = minute
        return Calendar.current.date(from: comps) ?? Date()
    }
}

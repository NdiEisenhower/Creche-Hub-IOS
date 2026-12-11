import Foundation

enum PortalMode: String, Equatable {
    case guest
    case parent
    case staff

    var badgeLabel: String? {
        switch self {
        case .guest: return nil
        case .parent: return "Parent Portal"
        case .staff: return "Staff Portal"
        }
    }

    static func detect(from url: URL?) -> PortalMode {
        guard let path = url?.path.lowercased() else { return .guest }

        if path.contains("/portal/parent/") {
            if path.hasSuffix("/login.php") || path.hasSuffix("/fix_id_number.php") || path.hasSuffix("/logout.php") {
                return .guest
            }
            return .parent
        }

        if path.contains("/portal/dashboard/") {
            return .staff
        }

        return .guest
    }
}

enum AppTab: String, CaseIterable, Identifiable, Codable {
    case home
    case parent
    case staff
    case checklist
    case apply

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Home"
        case .parent: return "Parent"
        case .staff: return "Staff"
        case .checklist: return "Checklist"
        case .apply: return "Apply"
        }
    }

    var navigationTitle: String {
        switch self {
        case .home: return "CrecheHub"
        case .parent: return "Parent Portal"
        case .staff: return "Staff Portal"
        case .checklist: return "Daily Checklist"
        case .apply: return "Own a Creche"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .parent: return "person.2.fill"
        case .staff: return "briefcase.fill"
        case .checklist: return "checklist"
        case .apply: return "building.2.fill"
        }
    }

    var isWebTab: Bool {
        self != .checklist
    }

    func url(language: CrecheLanguage) -> URL? {
        switch self {
        case .home:
            return URL(string: "https://daycare.cagisys.com/")
        case .parent:
            return URL(string: "https://daycare.cagisys.com/portal/parent/login.php?lang=\(language.rawValue)")
        case .staff:
            return URL(string: "https://daycare.cagisys.com/portal/login.php")
        case .apply:
            return URL(string: "https://daycare.cagisys.com/apply.php")
        case .checklist:
            return nil
        }
    }
}

enum BottomNavAction: Equatable, Identifiable {
    // Guest / Landing tabs
    case guestHome
    case guestParent
    case guestStaff
    case nativeChecklist
    case guestApply

    // Parent Portal tabs (mirrors CrecheHub Parent portal nav)
    case parentHome
    case parentFees
    case parentActivity
    case parentReports
    case parentMore

    // Staff Portal tabs (mirrors CrecheHub Staff portal nav)
    case staffHome
    case staffCheckIn
    case staffAdmin
    case staffReports
    case staffMore

    var id: String {
        switch self {
        case .guestHome: return "guestHome"
        case .guestParent: return "guestParent"
        case .guestStaff: return "guestStaff"
        case .nativeChecklist: return "nativeChecklist"
        case .guestApply: return "guestApply"
        case .parentHome: return "parentHome"
        case .parentFees: return "parentFees"
        case .parentActivity: return "parentActivity"
        case .parentReports: return "parentReports"
        case .parentMore: return "parentMore"
        case .staffHome: return "staffHome"
        case .staffCheckIn: return "staffCheckIn"
        case .staffAdmin: return "staffAdmin"
        case .staffReports: return "staffReports"
        case .staffMore: return "staffMore"
        }
    }

    var title: String {
        switch self {
        case .guestHome, .parentHome, .staffHome: return "Home"
        case .guestParent: return "Parent"
        case .guestStaff: return "Staff"
        case .nativeChecklist: return "Checklist"
        case .guestApply: return "Apply"
        case .parentFees: return "Fees"
        case .parentActivity: return "Activity"
        case .parentReports, .staffReports: return "Reports"
        case .parentMore, .staffMore: return "More"
        case .staffCheckIn:
            return Calendar.current.component(.hour, from: Date()) < 12 ? "Check-In" : "Check-Out"
        case .staffAdmin: return "Admin"
        }
    }

    var systemImage: String {
        switch self {
        case .guestHome, .parentHome, .staffHome: return "house.fill"
        case .guestParent: return "person.2.fill"
        case .guestStaff: return "briefcase.fill"
        case .nativeChecklist: return "checklist"
        case .guestApply: return "building.2.fill"
        case .parentFees: return "creditcard.fill"
        case .parentActivity: return "clock.arrow.circlepath"
        case .parentReports: return "doc.text.fill"
        case .staffCheckIn: return "person.crop.circle.badge.checkmark"
        case .staffAdmin: return "gauge"
        case .staffReports: return "doc.plaintext.fill"
        case .parentMore, .staffMore: return "square.grid.2x2.fill"
        }
    }

    func destinationURL(language: CrecheLanguage) -> URL? {
        switch self {
        case .guestHome:
            return URL(string: "https://daycare.cagisys.com/")
        case .guestParent:
            return URL(string: "https://daycare.cagisys.com/portal/parent/login.php?lang=\(language.rawValue)")
        case .guestStaff:
            return URL(string: "https://daycare.cagisys.com/portal/login.php")
        case .guestApply:
            return URL(string: "https://daycare.cagisys.com/apply.php")
        case .parentHome:
            return URL(string: "https://daycare.cagisys.com/portal/parent/home.php")
        case .parentFees:
            return URL(string: "https://daycare.cagisys.com/portal/parent/fees.php")
        case .parentActivity:
            return URL(string: "https://daycare.cagisys.com/portal/parent/activity.php")
        case .parentReports:
            return URL(string: "https://daycare.cagisys.com/portal/parent/report_card.php")
        case .staffHome:
            return URL(string: "https://daycare.cagisys.com/portal/dashboard/dashboard.php")
        case .staffCheckIn:
            return URL(string: "https://daycare.cagisys.com/portal/dashboard/checkin.php")
        case .staffAdmin:
            return URL(string: "https://daycare.cagisys.com/portal/dashboard/admin_overview.php")
        case .staffReports:
            return URL(string: "https://daycare.cagisys.com/portal/dashboard/report_card.php")
        case .nativeChecklist, .parentMore, .staffMore:
            return nil
        }
    }

    static func items(for mode: PortalMode) -> [BottomNavAction] {
        switch mode {
        case .guest:
            return [.guestHome, .guestParent, .guestStaff, .nativeChecklist, .guestApply]
        case .parent:
            return [.parentHome, .parentFees, .parentActivity, .parentReports, .parentMore]
        case .staff:
            return [.staffHome, .staffCheckIn, .staffAdmin, .staffReports, .staffMore]
        }
    }

    static func activeItem(for url: URL?, mode: PortalMode, showingChecklist: Bool) -> BottomNavAction {
        if showingChecklist {
            return mode == .guest ? .nativeChecklist : (mode == .parent ? .parentMore : .staffMore)
        }
        let path = (url?.path ?? "/").lowercased()
        switch mode {
        case .guest:
            if path.contains("/portal/parent/") { return .guestParent }
            if path.contains("/portal/login") { return .guestStaff }
            if path.contains("/apply") { return .guestApply }
            return .guestHome
        case .parent:
            if path.contains("fees.php") || path.contains("invoices.php") { return .parentFees }
            if path.contains("activity.php") { return .parentActivity }
            if path.contains("report_card.php") || path.contains("term_report.php") { return .parentReports }
            if path.contains("home.php") { return .parentHome }
            return .parentMore
        case .staff:
            if path.contains("checkin.php") || path.contains("rollcall.php") || path.contains("pickup.php") { return .staffCheckIn }
            if path.contains("admin_overview.php") { return .staffAdmin }
            if path.contains("report_card.php") || path.contains("term_reports.php") { return .staffReports }
            if path.contains("dashboard.php") { return .staffHome }
            return .staffMore
        }
    }
}

struct PortalMenuLink: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let systemImage: String
    let path: String
    let isDestructive: Bool

    init(
        title: String,
        subtitle: String,
        systemImage: String,
        path: String,
        isDestructive: Bool = false
    ) {
        self.id = path + "_" + title
        self.title = title
        self.subtitle = subtitle
        self.systemImage = systemImage
        self.path = path
        self.isDestructive = isDestructive
    }

    var url: URL? {
        URL(string: "https://daycare.cagisys.com\(path)")
    }
}

struct PortalMenuSection: Identifiable {
    let id: String
    let title: String
    let items: [PortalMenuLink]

    static let parentSections: [PortalMenuSection] = [
        PortalMenuSection(
            id: "parent_daily",
            title: "Daily Care & Check-In",
            items: [
                PortalMenuLink(title: "My Gate QR Code", subtitle: "Show your QR code to staff at the gate", systemImage: "qrcode", path: "/portal/parent/qr.php"),
                PortalMenuLink(title: "Daily Report Card", subtitle: "Food, nap, mood & nappy updates", systemImage: "doc.text.fill", path: "/portal/parent/report_card.php"),
                PortalMenuLink(title: "Report Absence", subtitle: "Let the creche know your child is away", systemImage: "calendar.badge.exclamationmark", path: "/portal/parent/absence.php"),
                PortalMenuLink(title: "Pickup People", subtitle: "Manage authorised collectors", systemImage: "person.fill.checkmark", path: "/portal/parent/pickup.php"),
                PortalMenuLink(title: "Health", subtitle: "Allergies, medication & health notes", systemImage: "cross.case.fill", path: "/portal/parent/health.php"),
                PortalMenuLink(title: "Transport", subtitle: "School transport updates & routes", systemImage: "bus.fill", path: "/portal/parent/transport.php")
            ]
        ),
        PortalMenuSection(
            id: "parent_updates",
            title: "Updates & Learning",
            items: [
                PortalMenuLink(title: "Photos", subtitle: "Classroom photo gallery", systemImage: "photo.on.rectangle.angled", path: "/portal/parent/gallery.php"),
                PortalMenuLink(title: "Term Reports", subtitle: "End-of-term progress reports", systemImage: "chart.bar.doc.horizontal.fill", path: "/portal/parent/term_report.php"),
                PortalMenuLink(title: "Calendar & Menu", subtitle: "This week's food & upcoming events", systemImage: "calendar", path: "/portal/parent/calendar_menu.php"),
                PortalMenuLink(title: "Community", subtitle: "Announcements & class parent chat", systemImage: "bubble.left.and.bubble.right.fill", path: "/portal/parent/community.php"),
                PortalMenuLink(title: "Learning", subtitle: "Themes & early learning activities", systemImage: "book.fill", path: "/portal/parent/learning.php"),
                PortalMenuLink(title: "Lost & Found", subtitle: "Report a lost item to staff", systemImage: "magnifyingglass.circle.fill", path: "/portal/parent/lost_found.php")
            ]
        ),
        PortalMenuSection(
            id: "parent_account",
            title: "Fees, Forms & Account",
            items: [
                PortalMenuLink(title: "Invoices & POP", subtitle: "Download invoices & upload proof of payment", systemImage: "doc.richtext.fill", path: "/portal/parent/invoices.php"),
                PortalMenuLink(title: "Forms to Sign", subtitle: "Outings, photo & POPIA consent forms", systemImage: "signature", path: "/portal/parent/consent.php"),
                PortalMenuLink(title: "Refer & Earn", subtitle: "Earn wallet cash for referring parents", systemImage: "gift.fill", path: "/portal/parent/refer_earn.php"),
                PortalMenuLink(title: "My Profile", subtitle: "Your details & your child's information", systemImage: "person.crop.circle.fill", path: "/portal/parent/profile.php"),
                PortalMenuLink(title: "Log Out", subtitle: "Sign out of Parent Portal", systemImage: "rectangle.portrait.and.arrow.right", path: "/portal/parent/logout.php", isDestructive: true)
            ]
        )
    ]

    static let staffSections: [PortalMenuSection] = [
        PortalMenuSection(
            id: "staff_care",
            title: "Daily Care & Safety",
            items: [
                PortalMenuLink(title: "Check-In / Check-Out", subtitle: "Sign children in & out for the day", systemImage: "person.crop.circle.badge.checkmark", path: "/portal/dashboard/checkin.php"),
                PortalMenuLink(title: "Emergency Roll Call", subtitle: "Fire drills & evacuations", systemImage: "bell.badge.fill", path: "/portal/dashboard/rollcall.php"),
                PortalMenuLink(title: "Safe Pickup", subtitle: "Authorised collectors, PINs & today's log", systemImage: "person.fill.checkmark", path: "/portal/dashboard/pickup.php"),
                PortalMenuLink(title: "Health & Incidents", subtitle: "Medicine today, incidents & allergies", systemImage: "cross.case.fill", path: "/portal/dashboard/health.php"),
                PortalMenuLink(title: "Visitors", subtitle: "See who is on the premises", systemImage: "person.badge.clock.fill", path: "/portal/dashboard/visitors.php"),
                PortalMenuLink(title: "Driver Route", subtitle: "Start a route & share van location", systemImage: "car.fill", path: "/portal/dashboard/drive.php"),
                PortalMenuLink(title: "Late Pick-Ups", subtitle: "Closing time & late fees", systemImage: "clock.badge.exclamationmark", path: "/portal/dashboard/late_pickups.php")
            ]
        ),
        PortalMenuSection(
            id: "staff_parents",
            title: "Classroom & Parent Comms",
            items: [
                PortalMenuLink(title: "Daily Report Cards", subtitle: "Write & send daily child reports", systemImage: "doc.plaintext.fill", path: "/portal/dashboard/report_card.php"),
                PortalMenuLink(title: "Term Reports", subtitle: "End-of-term progress reports", systemImage: "chart.bar.doc.horizontal.fill", path: "/portal/dashboard/term_reports.php"),
                PortalMenuLink(title: "Curriculum", subtitle: "Weekly themes & progress (ages 1–4)", systemImage: "book.fill", path: "/portal/dashboard/curriculum.php"),
                PortalMenuLink(title: "Photo Gallery", subtitle: "Share classroom photos with parents", systemImage: "photo.on.rectangle.angled", path: "/portal/dashboard/gallery.php"),
                PortalMenuLink(title: "Permission Slips", subtitle: "Outings, photo & POPIA consents", systemImage: "signature", path: "/portal/dashboard/consent.php"),
                PortalMenuLink(title: "Send Notification", subtitle: "Message parents directly", systemImage: "paperplane.fill", path: "/portal/dashboard/notify.php"),
                PortalMenuLink(title: "Community", subtitle: "Class chat & creche announcements", systemImage: "bubble.left.and.bubble.right.fill", path: "/portal/dashboard/community.php"),
                PortalMenuLink(title: "Calendar & Menu", subtitle: "Weekly meals & upcoming events", systemImage: "calendar", path: "/portal/dashboard/calendar_menu.php"),
                PortalMenuLink(title: "SMS All Parents", subtitle: "Broadcast an SMS to every parent", systemImage: "message.fill", path: "/portal/dashboard/broadcast_sms.php"),
                PortalMenuLink(title: "Lost & Found", subtitle: "Manage lost & returned items", systemImage: "magnifyingglass.circle.fill", path: "/portal/dashboard/lost_found.php")
            ]
        ),
        PortalMenuSection(
            id: "staff_admin",
            title: "Admin, Finance & HR",
            items: [
                PortalMenuLink(title: "Admin Dashboard", subtitle: "Full creche overview", systemImage: "gauge", path: "/portal/dashboard/admin_overview.php"),
                PortalMenuLink(title: "Admissions & Enrolment", subtitle: "Enquiries, waiting list & classes", systemImage: "person.badge.plus", path: "/portal/dashboard/admissions.php"),
                PortalMenuLink(title: "Attendance Register", subtitle: "Daily & monthly attendance records", systemImage: "checklist", path: "/portal/dashboard/attendance.php"),
                PortalMenuLink(title: "Classes", subtitle: "Manage classrooms & age groups", systemImage: "rectangle.3.group.fill", path: "/portal/dashboard/classes.php"),
                PortalMenuLink(title: "Payments & Billing", subtitle: "Track parent payments & balances", systemImage: "creditcard.fill", path: "/portal/dashboard/payments_and_billing.php"),
                PortalMenuLink(title: "Invoices", subtitle: "Generate & manage monthly invoices", systemImage: "doc.richtext.fill", path: "/portal/dashboard/invoices.php"),
                PortalMenuLink(title: "Bookkeeping", subtitle: "Expenses, income & statements", systemImage: "chart.pie.fill", path: "/portal/dashboard/accounting.php"),
                PortalMenuLink(title: "Staff HR & Roster", subtitle: "Roster, leave balances & contracts", systemImage: "person.3.fill", path: "/portal/dashboard/staff_hr.php"),
                PortalMenuLink(title: "Leave / Day Off", subtitle: "Apply for leave or time off", systemImage: "calendar.badge.clock", path: "/portal/dashboard/leave.php"),
                PortalMenuLink(title: "Compliance & Docs", subtitle: "Certificates, staff checks & ratios", systemImage: "checkmark.shield.fill", path: "/portal/dashboard/compliance.php"),
                PortalMenuLink(title: "Creche Settings", subtitle: "Portal configuration & integrations", systemImage: "slider.horizontal.3", path: "/portal/dashboard/settings.php"),
                PortalMenuLink(title: "Log Out", subtitle: "Sign out of Staff Portal", systemImage: "rectangle.portrait.and.arrow.right", path: "/portal/logout.php", isDestructive: true)
            ]
        )
    ]
}

enum CrecheLanguage: String, CaseIterable, Identifiable, Codable {
    case en = "en"
    case zu = "zu"
    case st = "st"
    case ve = "ve"
    case ts = "ts"
    case af = "af"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .en: return "English"
        case .zu: return "isiZulu"
        case .st: return "Sesotho"
        case .ve: return "Tshivenda"
        case .ts: return "Xitsonga"
        case .af: return "Afrikaans"
        }
    }
}

enum AppAppearance: String, CaseIterable, Identifiable, Codable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

struct ChecklistItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var category: ChecklistCategory
    var isCompleted: Bool = false

    static let defaultItems: [ChecklistItem] = [
        ChecklistItem(title: "Packed lunchbox & water bottle", category: .bag),
        ChecklistItem(title: "Spare set of labelled clothes", category: .bag),
        ChecklistItem(title: "Nappies & wet wipes", category: .bag),
        ChecklistItem(title: "Sunhat & sunscreen", category: .bag),
        ChecklistItem(title: "Medication or allergy note (if needed)", category: .health),
        ChecklistItem(title: "Signed parent communication book", category: .admin),
        ChecklistItem(title: "Confirm authorised pick-up person", category: .admin)
    ]
}

enum ChecklistCategory: String, CaseIterable, Identifiable, Codable {
    case bag = "Bag Essentials"
    case health = "Health & Care"
    case admin = "Check-In & Notes"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .bag: return "bag.fill"
        case .health: return "cross.case.fill"
        case .admin: return "doc.text.fill"
        }
    }
}

struct EmergencyCard: Codable, Equatable {
    var childName: String = ""
    var crecheName: String = ""
    var crechePhone: String = ""
    var emergencyContactName: String = ""
    var emergencyContactPhone: String = ""
    var allergiesOrNotes: String = ""

    var isEmpty: Bool {
        childName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        crecheName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        crechePhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        emergencyContactName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        emergencyContactPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        allergiesOrNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

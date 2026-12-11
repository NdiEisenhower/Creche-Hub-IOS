import Foundation
import Combine

final class ChecklistStore: ObservableObject {
    @Published var items: [ChecklistItem] = [] {
        didSet { saveItems() }
    }

    @Published var emergencyCard: EmergencyCard = EmergencyCard() {
        didSet { saveEmergencyCard() }
    }

    @Published var dailyNote: String = "" {
        didSet { UserDefaults.standard.set(dailyNote, forKey: Keys.dailyNote) }
    }

    private enum Keys {
        static let items = "crechehub.checklist.items.v1"
        static let emergencyCard = "crechehub.emergencyCard.v1"
        static let dailyNote = "crechehub.dailyNote.v1"
        static let lastResetDate = "crechehub.checklist.lastResetDate"
    }

    var completedCount: Int {
        items.filter { $0.isCompleted }.count
    }

    var progress: Double {
        guard !items.isEmpty else { return 0 }
        return Double(completedCount) / Double(items.count)
    }

    init() {
        load()
        resetIfNewDay()
    }

    func toggle(_ item: ChecklistItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[idx].isCompleted.toggle()
        if items[idx].isCompleted {
            HapticManager.lightImpact()
        } else {
            HapticManager.selection()
        }
    }

    func addItem(title: String, category: ChecklistCategory) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        items.append(ChecklistItem(title: trimmed, category: category))
        HapticManager.success()
    }

    func deleteItem(id: UUID) {
        items.removeAll { $0.id == id }
    }

    func resetAllChecks() {
        for idx in items.indices {
            items[idx].isCompleted = false
        }
        UserDefaults.standard.set(Self.todayKey(), forKey: Keys.lastResetDate)
        HapticManager.mediumImpact()
    }

    func restoreDefaultItems() {
        items = ChecklistItem.defaultItems
        HapticManager.mediumImpact()
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: Keys.items),
           let decoded = try? JSONDecoder().decode([ChecklistItem].self, from: data),
           !decoded.isEmpty {
            self.items = decoded
        } else {
            self.items = ChecklistItem.defaultItems
        }

        if let cardData = UserDefaults.standard.data(forKey: Keys.emergencyCard),
           let decodedCard = try? JSONDecoder().decode(EmergencyCard.self, from: cardData) {
            self.emergencyCard = decodedCard
        }

        self.dailyNote = UserDefaults.standard.string(forKey: Keys.dailyNote) ?? ""
    }

    private func saveItems() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: Keys.items)
        }
    }

    private func saveEmergencyCard() {
        if let data = try? JSONEncoder().encode(emergencyCard) {
            UserDefaults.standard.set(data, forKey: Keys.emergencyCard)
        }
    }

    private func resetIfNewDay() {
        let today = Self.todayKey()
        let lastReset = UserDefaults.standard.string(forKey: Keys.lastResetDate)
        if lastReset != nil && lastReset != today {
            for idx in items.indices {
                items[idx].isCompleted = false
            }
        }
        UserDefaults.standard.set(today, forKey: Keys.lastResetDate)
    }

    private static func todayKey() -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
}

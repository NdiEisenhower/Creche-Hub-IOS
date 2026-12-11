import SwiftUI
import UIKit

struct ChecklistView: View {
    @EnvironmentObject var store: ChecklistStore
    @EnvironmentObject var settings: AppSettings

    @State private var showingAddItem = false
    @State private var showingEmergencyEditor = false
    @State private var newItemTitle = ""
    @State private var newItemCategory: ChecklistCategory = .bag
    @State private var showingResetAlert = false

    let onOpenSettings: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                progressHeaderCard

                emergencySummaryCard

                ForEach(ChecklistCategory.allCases) { category in
                    let categoryItems = store.items.filter { $0.category == category }
                    if !categoryItems.isEmpty {
                        categorySection(category: category, items: categoryItems)
                    }
                }

                dailyNoteCard

                actionsRow
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 24)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .sheet(isPresented: $showingAddItem) {
            addItemSheet
        }
        .sheet(isPresented: $showingEmergencyEditor) {
            EmergencyCardEditorSheet(card: $store.emergencyCard)
        }
        .alert("Reset Today's Checklist?", isPresented: $showingResetAlert) {
            Button("Reset All Checks", role: .destructive) {
                store.resetAllChecks()
            }
            Button("Restore Default Items") {
                store.restoreDefaultItems()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Uncheck all items for a fresh daycare morning, or restore the default CrecheHub bag items.")
        }
    }

    private var progressHeaderCard: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.25), lineWidth: 7)
                    .frame(width: 60, height: 60)

                Circle()
                    .trim(from: 0, to: CGFloat(store.progress))
                    .stroke(CrecheTheme.sun, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .frame(width: 60, height: 60)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.25), value: store.progress)

                Text("\(Int((store.progress * 100).rounded()))%")
                    .font(.caption.weight(.bold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Morning Bag Checklist")
                    .font(.headline)
                    .foregroundColor(.white)
                Text("\(store.completedCount) of \(store.items.count) ready for creche")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.88))
                Text("Available offline • Auto-resets daily")
                    .font(.caption)
                    .foregroundColor(CrecheTheme.sun)
            }

            Spacer()

            Button {
                showingAddItem = true
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(.white)
            }
            .accessibilityLabel("Add checklist item")
        }
        .padding(16)
        .background(CrecheTheme.headerGradient)
        .cornerRadius(18)
        .shadow(color: CrecheTheme.lagoon.opacity(0.22), radius: 10, y: 4)
    }

    private var emergencySummaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Offline Child & Creche Card", systemImage: "heart.text.square.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(CrecheTheme.lagoonDeep)
                Spacer()
                Button(store.emergencyCard.isEmpty ? "Set Up" : "Edit") {
                    showingEmergencyEditor = true
                }
                .font(.subheadline.weight(.semibold))
                .foregroundColor(CrecheTheme.lagoon)
            }

            if store.emergencyCard.isEmpty {
                Text("Save your child's creche phone number, emergency contact, and allergy notes for instant offline access.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    if !store.emergencyCard.childName.isEmpty || !store.emergencyCard.crecheName.isEmpty {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                if !store.emergencyCard.childName.isEmpty {
                                    Text(store.emergencyCard.childName)
                                        .font(.headline)
                                }
                                if !store.emergencyCard.crecheName.isEmpty {
                                    Text(store.emergencyCard.crecheName)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                            }
                            Spacer()
                        }
                    }

                    HStack(spacing: 10) {
                        if !store.emergencyCard.crechePhone.isEmpty {
                            callButton(title: "Call Creche", phone: store.emergencyCard.crechePhone)
                        }
                        if !store.emergencyCard.emergencyContactPhone.isEmpty {
                            let label = store.emergencyCard.emergencyContactName.isEmpty
                                ? "Emergency"
                                : store.emergencyCard.emergencyContactName
                            callButton(title: label, phone: store.emergencyCard.emergencyContactPhone)
                        }
                    }

                    if !store.emergencyCard.allergiesOrNotes.isEmpty {
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption)
                                .foregroundColor(.orange)
                                .padding(.top, 2)
                            Text(store.emergencyCard.allergiesOrNotes)
                                .font(.footnote)
                                .foregroundColor(.primary)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(10)
                    }
                }
            }
        }
        .padding(16)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    private func callButton(title: String, phone: String) -> some View {
        Button {
            let cleaned = phone.filter { "0123456789+".contains($0) }
            if let url = URL(string: "tel://\(cleaned)"), !cleaned.isEmpty {
                UIApplication.shared.open(url)
            }
        } label: {
            Label(title, systemImage: "phone.fill")
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(CrecheTheme.lagoon.opacity(0.14))
                .foregroundColor(CrecheTheme.lagoonDeep)
                .cornerRadius(10)
        }
    }

    private func categorySection(category: ChecklistCategory, items: [ChecklistItem]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(category.rawValue, systemImage: category.systemImage)
                .font(.subheadline.weight(.bold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    HStack(spacing: 12) {
                        Button {
                            store.toggle(item)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 22))
                                    .foregroundColor(item.isCompleted ? CrecheTheme.lagoon : .secondary)

                                Text(item.title)
                                    .font(.body)
                                    .strikethrough(item.isCompleted, color: .secondary)
                                    .foregroundColor(item.isCompleted ? .secondary : .primary)
                                    .multilineTextAlignment(.leading)

                                Spacer()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            store.deleteItem(id: item.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.caption)
                                .foregroundColor(.secondary.opacity(0.7))
                                .padding(6)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Delete \(item.title)")
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)

                    if index < items.count - 1 {
                        Divider().padding(.leading, 48)
                    }
                }
            }
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(16)
        }
    }

    private var dailyNoteCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Today's Teacher Note / Reminder", systemImage: "note.text")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.secondary)
                .padding(.horizontal, 4)

            TextEditor(text: $store.dailyNote)
                .frame(minHeight: 88)
                .padding(8)
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(14)
                .overlay(
                    Group {
                        if store.dailyNote.isEmpty {
                            Text("e.g. Grandma is collecting at 16:00, or reminder about extra jerseys...")
                                .font(.footnote)
                                .foregroundColor(.secondary.opacity(0.75))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 16)
                                .allowsHitTesting(false)
                        }
                    },
                    alignment: .topLeading
                )
        }
    }

    private var actionsRow: some View {
        HStack(spacing: 12) {
            Button {
                onOpenSettings()
            } label: {
                Label(
                    (settings.dropOffReminderEnabled || settings.pickUpReminderEnabled)
                        ? "Reminders On"
                        : "Set Reminders",
                    systemImage: "bell.badge.fill"
                )
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(CrecheTheme.lagoon.opacity(0.14))
                .foregroundColor(CrecheTheme.lagoonDeep)
                .cornerRadius(14)
            }

            Button {
                showingResetAlert = true
            } label: {
                Label("Reset", systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .foregroundColor(.primary)
                    .cornerRadius(14)
            }
        }
    }

    private var addItemSheet: some View {
        NavigationView {
            Form {
                Section(header: Text("Item Details")) {
                    TextField("e.g. Extra blanket or asthma pump", text: $newItemTitle)
                    Picker("Category", selection: $newItemCategory) {
                        ForEach(ChecklistCategory.allCases) { cat in
                            Text(cat.rawValue).tag(cat)
                        }
                    }
                }
            }
            .navigationTitle("Add Checklist Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        newItemTitle = ""
                        showingAddItem = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        store.addItem(title: newItemTitle, category: newItemCategory)
                        newItemTitle = ""
                        showingAddItem = false
                    }
                    .disabled(newItemTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}

private struct EmergencyCardEditorSheet: View {
    @Binding var card: EmergencyCard
    @Environment(\.presentationMode) private var presentationMode

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Child & Creche")) {
                    TextField("Child's Name", text: $card.childName)
                    TextField("Creche / Daycare Name", text: $card.crecheName)
                    TextField("Creche Phone Number", text: $card.crechePhone)
                        .keyboardType(.phonePad)
                }

                Section(header: Text("Emergency Contact")) {
                    TextField("Contact Name", text: $card.emergencyContactName)
                    TextField("Contact Phone Number", text: $card.emergencyContactPhone)
                        .keyboardType(.phonePad)
                }

                Section(header: Text("Allergies & Medical Notes")) {
                    TextEditor(text: $card.allergiesOrNotes)
                        .frame(minHeight: 90)
                }
            }
            .navigationTitle("Emergency Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        HapticManager.success()
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}

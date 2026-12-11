import SwiftUI

struct PortalDirectorySheet: View {
    let mode: PortalMode
    let onSelectURL: (URL) -> Void
    let onOpenChecklist: () -> Void
    let onOpenSettings: () -> Void
    let onOpenWebMenu: () -> Void

    @Environment(\.presentationMode) private var presentationMode
    @State private var searchText: String = ""

    private var sections: [PortalMenuSection] {
        let base = (mode == .staff) ? PortalMenuSection.staffSections : PortalMenuSection.parentSections
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return base }

        return base.compactMap { section in
            let filtered = section.items.filter {
                $0.title.lowercased().contains(query) || $0.subtitle.lowercased().contains(query)
            }
            return filtered.isEmpty ? nil : PortalMenuSection(id: section.id, title: section.title, items: filtered)
        }
    }

    var body: some View {
        NavigationView {
            List {
                if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Section(header: Text("Native iOS Tools")) {
                        Button {
                            presentationMode.wrappedValue.dismiss()
                            onOpenChecklist()
                        } label: {
                            HStack(spacing: 12) {
                                iconBadge("checklist", color: CrecheTheme.lagoon)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Daily Bag Checklist & Emergency Card")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(.primary)
                                    Text("Works offline • Auto-resets every morning")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }

                        Button {
                            presentationMode.wrappedValue.dismiss()
                            onOpenSettings()
                        } label: {
                            HStack(spacing: 12) {
                                iconBadge("gearshape.fill", color: CrecheTheme.tide)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("App Settings & Reminders")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(.primary)
                                    Text("Face ID lock, reminders, language & theme")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }

                        Button {
                            presentationMode.wrappedValue.dismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                onOpenWebMenu()
                            }
                        } label: {
                            HStack(spacing: 12) {
                                iconBadge("phone.fill", color: .green)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("In-App Call & Full Portal Drawer")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(.primary)
                                    Text("Open CrecheHub voice/video calls & web menu")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                ForEach(sections) { section in
                    Section(header: Text(section.title)) {
                        ForEach(section.items) { item in
                            Button {
                                if let url = item.url {
                                    HapticManager.selection()
                                    presentationMode.wrappedValue.dismiss()
                                    onSelectURL(url)
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    iconBadge(
                                        item.systemImage,
                                        color: item.isDestructive
                                            ? .red
                                            : (mode == .staff ? CrecheTheme.tide : CrecheTheme.lagoon)
                                    )
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundColor(item.isDestructive ? .red : .primary)
                                        Text(item.subtitle)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $searchText, prompt: "Search \(mode == .staff ? "staff tools" : "parent features")")
            .navigationTitle(mode == .staff ? "Staff Menu" : "Parent Menu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
        .accentColor(CrecheTheme.lagoon)
    }

    private func iconBadge(_ systemName: String, color: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(color.opacity(0.15))
                .frame(width: 34, height: 34)
            Image(systemName: systemName)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(color)
        }
    }
}

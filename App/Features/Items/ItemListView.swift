import SwiftUI

struct ItemListView: View {
    @Bindable var model: ItemListModel
    @State private var showNewItem = false

    var body: some View {
        NavigationStack {
            Group {
                if model.filtered.isEmpty && model.hasLoaded && model.searchText.isEmpty {
                    ContentUnavailableView(
                        "No items yet",
                        systemImage: "square.stack",
                        description: Text("Tap + to create your first item.")
                    )
                } else {
                    List {
                        if model.isOffline {
                            Label("Offline — showing cached data", systemImage: "wifi.slash")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        ForEach(model.filtered) { item in
                            NavigationLink(value: item.id) {
                                ItemRow(item: item)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Items")
            .navigationDestination(for: UUID.self) { id in
                ItemDetailView(model: model, itemID: id)
            }
            .searchable(text: $model.searchText)
            .refreshable { await model.load() }
            .toolbar {
                Button("New Item", systemImage: "plus") {
                    showNewItem = true
                }
                .accessibilityIdentifier("new-item")
            }
            .sheet(isPresented: $showNewItem) {
                ItemEditView(model: model, mode: .create)
            }
            .overlay {
                if let message = model.errorMessage, model.items.isEmpty {
                    ContentUnavailableView(
                        "Couldn't load items",
                        systemImage: "exclamationmark.triangle",
                        description: Text(message)
                    )
                }
            }
        }
        .task { await model.load() }
    }
}

struct ItemRow: View {
    let item: Item

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(item.title)
                .font(.headline)
                .lineLimit(1)
            if let subtitle = item.subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            if !item.tags.isEmpty {
                Text(item.tags.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 2)
    }
}

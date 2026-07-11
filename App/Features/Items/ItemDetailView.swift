import SwiftUI

struct ItemDetailView: View {
    @Bindable var model: ItemListModel
    let itemID: UUID
    @State private var showEdit = false
    @State private var showDeleteConfirm = false
    @State private var errorMessage: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            if let item = model.item(id: itemID) {
                List {
                    Section {
                        Text(item.title)
                            .font(.title2.bold())
                        if let subtitle = item.subtitle {
                            Text(subtitle)
                                .foregroundStyle(.secondary)
                        }
                        if !item.tags.isEmpty {
                            Text(item.tags.joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    if let body = item.body {
                        Section("Notes") {
                            Text(body)
                        }
                    }
                    Section {
                        LabeledContent(
                            "Created",
                            value: item.insertedAt.formatted(date: .abbreviated, time: .shortened))
                        LabeledContent(
                            "Updated",
                            value: item.updatedAt.formatted(date: .abbreviated, time: .shortened))
                    }
                    Section {
                        Button("Delete Item", role: .destructive) {
                            showDeleteConfirm = true
                        }
                        .accessibilityIdentifier("delete-item")
                    }
                }
                .navigationTitle("Detail")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    Button("Edit") { showEdit = true }
                        .accessibilityIdentifier("edit-item")
                }
                .sheet(isPresented: $showEdit) {
                    ItemEditView(model: model, mode: .edit(item))
                }
                .confirmationDialog(
                    "Delete this item?", isPresented: $showDeleteConfirm, titleVisibility: .visible
                ) {
                    Button("Delete", role: .destructive) {
                        Task {
                            do {
                                try await model.delete(id: itemID)
                                dismiss()
                            } catch let error as APIError {
                                errorMessage = error.userMessage
                            } catch {
                                errorMessage = error.localizedDescription
                            }
                        }
                    }
                }
                .alert(
                    "Couldn't delete", isPresented: .constant(errorMessage != nil),
                    actions: { Button("OK") { errorMessage = nil } },
                    message: { Text(errorMessage ?? "") }
                )
            } else {
                ContentUnavailableView("Item not found", systemImage: "questionmark.square")
            }
        }
    }
}

import SwiftUI

struct ItemEditView: View {
    enum Mode {
        case create
        case edit(Item)
    }

    @Bindable var model: ItemListModel
    let mode: Mode
    @State private var draft: ItemDraft
    @State private var tagsText: String
    @State private var errorMessage: String?
    @State private var saving = false
    @Environment(\.dismiss) private var dismiss

    init(model: ItemListModel, mode: Mode) {
        self.model = model
        self.mode = mode
        switch mode {
        case .create:
            _draft = State(initialValue: ItemDraft())
            _tagsText = State(initialValue: "")
        case .edit(let item):
            _draft = State(initialValue: ItemDraft(from: item))
            _tagsText = State(initialValue: item.tags.joined(separator: ", "))
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title", text: $draft.title)
                    .accessibilityIdentifier("edit-title")
                TextField("Subtitle", text: $draft.subtitle)
                    .accessibilityIdentifier("edit-subtitle")
                Section("Notes") {
                    TextEditor(text: $draft.body)
                        .frame(minHeight: 120)
                        .accessibilityIdentifier("edit-body")
                }
                Section("Tags (comma-separated)") {
                    TextField("coffee, research", text: $tagsText)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .accessibilityIdentifier("edit-tags")
                }
                if let errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                        .font(.footnote)
                }
            }
            .navigationTitle(isCreate ? "New Item" : "Edit Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(saving || draft.title.isEmpty)
                        .accessibilityIdentifier("edit-save")
                }
            }
        }
    }

    private var isCreate: Bool {
        if case .create = mode { return true }
        return false
    }

    private func save() {
        draft.tags =
            tagsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        saving = true
        Task {
            defer { saving = false }
            do {
                switch mode {
                case .create:
                    try await model.create(draft)
                case .edit(let item):
                    try await model.update(id: item.id, draft)
                }
                dismiss()
            } catch let error as APIError {
                errorMessage = error.userMessage
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}

import SwiftUI
import UIKit

struct SavedReferencesView: View {
    @ObservedObject var savedVM: SavedReferencesViewModel

    var body: some View {
        VStack(spacing: 0) {
            if let error = savedVM.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .padding(8)
            }

            if !savedVM.isLoaded {
                ProgressView("Loading…").padding()
                Spacer()
            } else if savedVM.references.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "tray")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("No saved references yet")
                        .foregroundStyle(.secondary)
                }
                Spacer()
            } else if savedVM.visibleReferences.isEmpty {
                Spacer()
                Text("No references match this filter.")
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                List(savedVM.visibleReferences) { reference in
                    NavigationLink(value: Route.detail(reference.id)) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(reference.title)
                                .font(.headline)
                                .lineLimit(2)
                            Text(reference.assignmentLabel.isEmpty ? "No assignment" : reference.assignmentLabel)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Saved References")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Picker("Sort", selection: $savedVM.newestFirst) {
                        Text("Newest first").tag(true)
                        Text("Oldest first").tag(false)
                    }
                    Picker("Assignment", selection: $savedVM.filterLabel) {
                        Text("All assignments").tag(String?.none)
                        ForEach(savedVM.assignmentLabels, id: \.self) { label in
                            Text(label).tag(String?.some(label))
                        }
                    }
                } label: {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                }
            }
        }
    }
}

struct SavedDetailView: View {
    @ObservedObject var savedVM: SavedReferencesViewModel
    let referenceID: String

    @Environment(\.dismiss) private var dismiss
    @State private var label = ""
    @State private var note = ""
    @State private var didLoad = false
    @State private var showDeleteDialog = false
    @State private var feedback: FeedbackMessage?

    private var reference: SavedReference? {
        savedVM.references.first { $0.id == referenceID }
    }

    var body: some View {
        ScrollView {
            if let reference {
                VStack(alignment: .leading, spacing: 16) {
                    Text(reference.title)
                        .font(.title3.bold())

                    CitationTextView(head: reference.citationHead,
                                     italic: reference.citationItalic,
                                     tail: reference.citationTail)

                    TextField("Assignment label", text: $label)
                        .textFieldStyle(.roundedBorder)

                    TextField("Note (optional)", text: $note, axis: .vertical)
                        .lineLimit(3...6)
                        .textFieldStyle(.roundedBorder)

                    Button {
                        Task {
                            let ok = await savedVM.update(reference, label: label, note: note)
                            feedback = FeedbackMessage(text: ok ? "Changes saved." : "Couldn't save changes.",
                                                       isError: !ok)
                        }
                    } label: {
                        Label("Save Changes", systemImage: "checkmark")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    Button {
                        UIPasteboard.general.string = reference.citationText
                        feedback = FeedbackMessage(text: "Copied to clipboard.", isError: false)
                    } label: {
                        Label("Copy Citation", systemImage: "doc.on.doc")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button(role: .destructive) {
                        showDeleteDialog = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    if let feedback {
                        FeedbackLabel(message: feedback)
                    }
                }
                .padding()
                .confirmationDialog("Delete this reference?",
                                    isPresented: $showDeleteDialog,
                                    titleVisibility: .visible) {
                    Button("Delete", role: .destructive) {
                        Task {
                            if await savedVM.delete(reference) { dismiss() }
                        }
                    }
                    Button("Cancel", role: .cancel) {}
                }
            } else {
                Text("This reference is no longer available.")
                    .foregroundStyle(.secondary)
                    .padding()
            }
        }
        .navigationTitle("Reference")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !didLoad, let reference {
                label = reference.assignmentLabel
                note = reference.note ?? ""
                didLoad = true
            }
        }
    }
}

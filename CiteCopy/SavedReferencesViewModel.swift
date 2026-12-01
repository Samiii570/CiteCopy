import Foundation
import FirebaseFirestore

enum SaveOutcome {
    case saved
    case duplicate(String)
    case failed(String)
}

@MainActor
final class SavedReferencesViewModel: ObservableObject {
    @Published private(set) var references: [SavedReference] = []
    @Published private(set) var isLoaded = false
    @Published var errorMessage: String?

    @Published var newestFirst = true
    @Published var filterLabel: String?

    private let db = Firestore.firestore()
    private var uid: String?
    private var listener: ListenerRegistration?

    var visibleReferences: [SavedReference] {
        let filtered = references.filter { ref in
            filterLabel == nil || ref.assignmentLabel == filterLabel
        }
        return filtered.sorted { newestFirst ? $0.createdAt > $1.createdAt : $0.createdAt < $1.createdAt }
    }

    var assignmentLabels: [String] {
        Array(Set(references.map { $0.assignmentLabel }.filter { !$0.isEmpty })).sorted()
    }

    private func collection(_ uid: String) -> CollectionReference {
        db.collection("users").document(uid).collection("references")
    }

    func startListening(uid: String) {
        if self.uid == uid, listener != nil { return }
        stopListening()
        self.uid = uid

        listener = collection(uid)
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                let items = snapshot?.documents.compactMap {
                    SavedReference(id: $0.documentID, data: $0.data())
                }
                let message = error?.localizedDescription
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if let message {
                        self.errorMessage = message
                        return
                    }
                    self.references = items ?? []
                    self.isLoaded = true
                    self.errorMessage = nil
                }
            }
    }

    func stopListening() {
        listener?.remove()
        listener = nil
        uid = nil
        references = []
        isLoaded = false
        errorMessage = nil
        filterLabel = nil
    }

    func save(work: Work, citation: FormattedCitation, assignment: String) async -> SaveOutcome {
        guard let uid else { return .failed("You're signed out. Sign in again to save.") }
        let normalized = work.doi.trimmed.lowercased()

        if let existing = references.first(where: { $0.normalizedDOI == normalized }) {
            return .duplicate(existing.id)
        }

        let now = Timestamp(date: Date())
        let data: [String: Any] = [
            "normalizedDOI": normalized,
            "title": citation.titleText,
            "citationText": citation.text,
            "citationHead": citation.head,
            "citationItalic": citation.italic,
            "citationTail": citation.tail,
            "assignmentLabel": assignment.trimmed,
            "createdAt": now,
            "updatedAt": now
        ]

        do {
            try await collection(uid).document().setData(data)
            return .saved
        } catch {
            return .failed("Couldn't save: \(error.localizedDescription)")
        }
    }

    func update(_ reference: SavedReference, label: String, note: String) async -> Bool {
        guard let uid else { return false }
        let cleanNote = note.trimmed
        var fields: [String: Any] = [
            "assignmentLabel": label.trimmed,
            "updatedAt": Timestamp(date: Date())
        ]
        fields["note"] = cleanNote.isEmpty ? FieldValue.delete() : cleanNote

        do {
            try await collection(uid).document(reference.id).updateData(fields)
            return true
        } catch {
            errorMessage = "Couldn't update: \(error.localizedDescription)"
            return false
        }
    }

    func delete(_ reference: SavedReference) async -> Bool {
        guard let uid else { return false }
        do {
            try await collection(uid).document(reference.id).delete()
            return true
        } catch {
            errorMessage = "Couldn't delete: \(error.localizedDescription)"
            return false
        }
    }
}

extension SavedReference {
    init?(id: String, data: [String: Any]) {
        guard let doi = data["normalizedDOI"] as? String,
              let title = data["title"] as? String,
              let head = data["citationHead"] as? String,
              let italic = data["citationItalic"] as? String,
              let tail = data["citationTail"] as? String else {
            return nil
        }
        self.id = id
        self.normalizedDOI = doi
        self.title = title
        self.citationHead = head
        self.citationItalic = italic
        self.citationTail = tail
        self.assignmentLabel = data["assignmentLabel"] as? String ?? ""
        self.note = data["note"] as? String
        self.createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        self.updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue() ?? Date()
    }
}

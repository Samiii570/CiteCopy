import SwiftUI
import UIKit

struct CitationTextView: View {
    let head: String
    let italic: String
    let tail: String

    private var attributed: AttributedString {
        var result = AttributedString(head)
        var middle = AttributedString(italic)
        middle.font = .body.italic()
        result.append(middle)
        result.append(AttributedString(tail))
        return result
    }

    var body: some View {
        Text(attributed)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Color.secondary.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct FeedbackLabel: View {
    let message: FeedbackMessage

    var body: some View {
        Label(message.text, systemImage: message.isError ? "xmark.octagon" : "checkmark.circle")
            .font(.footnote)
            .foregroundStyle(message.isError ? Color.red : Color.green)
    }
}

struct ReferencePreviewView: View {
    @ObservedObject var lookupVM: LookupViewModel
    @ObservedObject var savedVM: SavedReferencesViewModel
    @Binding var path: NavigationPath

    @State private var assignment = ""
    @State private var feedback: FeedbackMessage?
    @State private var isSaving = false

    var body: some View {
        ScrollView {
            if case .success(let work, let citation) = lookupVM.state {
                VStack(alignment: .leading, spacing: 16) {
                    Text(citation.titleText)
                        .font(.title3.bold())

                    Label("APA 7th edition", systemImage: "text.book.closed")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    CitationTextView(head: citation.head, italic: citation.italic, tail: citation.tail)

                    if !citation.warnings.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(citation.warnings, id: \.self) { warning in
                                Label(warning, systemImage: "exclamationmark.triangle")
                                    .font(.footnote)
                                    .foregroundStyle(.orange)
                            }
                        }
                    }

                    TextField("Assignment label (optional)", text: $assignment)
                        .textFieldStyle(.roundedBorder)

                    Button {
                        copy(citation)
                    } label: {
                        Label("Copy Citation", systemImage: "doc.on.doc")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        Task { await save(work: work, citation: citation) }
                    } label: {
                        HStack {
                            if isSaving { ProgressView() }
                            Label("Save Reference", systemImage: "square.and.arrow.down")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isSaving)

                    if let feedback {
                        FeedbackLabel(message: feedback)
                    }

                    Text("Copy uses plain text. Apply italics to the journal title and volume in your document.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding()
            } else {
                Text("No lookup result. Go back and look up a DOI.")
                    .foregroundStyle(.secondary)
                    .padding()
            }
        }
        .navigationTitle("Reference Preview")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func copy(_ citation: FormattedCitation) {
        UIPasteboard.general.string = citation.text
        feedback = FeedbackMessage(text: "Copied to clipboard.", isError: false)
    }

    private func save(work: Work, citation: FormattedCitation) async {
        isSaving = true
        let outcome = await savedVM.save(work: work, citation: citation, assignment: assignment)
        isSaving = false

        switch outcome {
        case .saved:
            feedback = FeedbackMessage(text: "Saved. Find it under Saved References.", isError: false)
        case .duplicate(let existingID):
            feedback = FeedbackMessage(text: "Already saved. Opening the existing reference.", isError: false)
            path.append(Route.detail(existingID))
        case .failed(let message):
            feedback = FeedbackMessage(text: message, isError: true)
        }
    }
}

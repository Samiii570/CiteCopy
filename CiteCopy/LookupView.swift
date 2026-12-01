import SwiftUI

struct DOIField: View {
    @Binding var text: String

    var body: some View {
        HStack {
            Image(systemName: "link")
                .foregroundStyle(.secondary)
            TextField("Paste a DOI or doi.org link", text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.secondary.opacity(0.4))
        )
    }
}

struct LookupView: View {
    @ObservedObject var viewModel: LookupViewModel
    @Binding var path: NavigationPath
    @EnvironmentObject var auth: AuthViewModel

    @State private var doiInput = ""

    private var isFormValid: Bool { !doiInput.trimmed.isEmpty }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Turn a DOI into an APA 7 reference.")
                    .foregroundStyle(.secondary)

                DOIField(text: $doiInput)

                Button {
                    Task { await runLookup() }
                } label: {
                    HStack {
                        if viewModel.isLoading { ProgressView() }
                        Text(viewModel.isLoading ? "Looking up…" : "Look Up")
                            .bold()
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.isLoading || !isFormValid)

                stateView

                Toggle("Use offline sample (demo fallback)", isOn: $viewModel.useOfflineSample)
                    .font(.footnote)

                NavigationLink(value: Route.saved) {
                    Label("Saved References", systemImage: "books.vertical")
                }
                .padding(.top, 8)

                #if DEBUG
                Button("Run Lab 1 console demos") { LabConcepts.runAll() }
                    .font(.footnote)
                #endif
            }
            .padding()
        }
        .navigationTitle("Look Up")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Sign Out") { auth.signOut() }
            }
        }
    }

    @ViewBuilder
    private var stateView: some View {
        switch viewModel.state {
        case .idle:
            Text("Try 10.1038/nature14539")
                .font(.footnote)
                .foregroundStyle(.secondary)
        case .loading:
            Text("Contacting Crossref…")
                .font(.footnote)
                .foregroundStyle(.secondary)
        case .success:
            Text("Reference ready. Tap Look Up again to reopen it.")
                .font(.footnote)
                .foregroundStyle(.green)
        case .failure(let error):
            VStack(alignment: .leading, spacing: 8) {
                Label(error.localizedDescription, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(.red)
                if error.isRetryable {
                    Button("Retry") { Task { await runLookup() } }
                        .buttonStyle(.bordered)
                }
            }
        }
    }

    private func runLookup() async {
        await viewModel.lookUp(input: doiInput)
        if case .success = viewModel.state {
            path.append(Route.preview)
        }
    }
}

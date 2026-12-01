import SwiftUI

struct RootView: View {
    @EnvironmentObject var auth: AuthViewModel

    var body: some View {
        if auth.isSignedIn {
            MainView()
        } else {
            SignInView()
        }
    }
}

struct MainView: View {
    @EnvironmentObject var auth: AuthViewModel
    @StateObject private var lookupVM = LookupViewModel()
    @StateObject private var savedVM = SavedReferencesViewModel()
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            LookupView(viewModel: lookupVM, path: $path)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .preview:
                        ReferencePreviewView(lookupVM: lookupVM, savedVM: savedVM, path: $path)
                    case .saved:
                        SavedReferencesView(savedVM: savedVM)
                    case .detail(let id):
                        SavedDetailView(savedVM: savedVM, referenceID: id)
                    }
                }
        }
        .onAppear {
            if let uid = auth.uid {
                savedVM.startListening(uid: uid)
            }
        }
        .onDisappear {
            savedVM.stopListening()
        }
    }
}

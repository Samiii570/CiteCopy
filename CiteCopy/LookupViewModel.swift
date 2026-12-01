import Foundation

enum LookupState {
    case idle
    case loading
    case success(Work, FormattedCitation)
    case failure(LookupError)
}

@MainActor
final class LookupViewModel: ObservableObject {
    @Published private(set) var state: LookupState = .idle
    @Published var useOfflineSample = false

    private let liveService: DOILookupService
    private let sampleService: DOILookupService

    init(live: DOILookupService = CrossrefService(),
         sample: DOILookupService = StubLookupService()) {
        self.liveService = live
        self.sampleService = sample
    }

    var isLoading: Bool {
        if case .loading = state { return true }
        return false
    }

    func lookUp(input: String) async {
        guard !isLoading else { return }
        state = .loading
        do {
            let doi = try DOIParser.normalize(input)
            let service = useOfflineSample ? sampleService : liveService
            let work = try await service.fetchWork(doi: doi)
            let citation = try CitationFormatter.format(work)
            state = .success(work, citation)
        } catch let error as LookupError {
            state = .failure(error)
        } catch {
            state = .failure(.network)
        }
    }

    func reset() {
        state = .idle
    }
}

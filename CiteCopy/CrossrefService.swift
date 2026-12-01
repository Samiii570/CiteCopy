import Foundation

enum Config {
    static let contactEmail = ""
    static let userAgentName = "CiteCopy/1.0 (KUET CSE 3218 student project)"
}

protocol DOILookupService {
    func fetchWork(doi: String) async throws -> Work
}

final class CrossrefService: DOILookupService {
    static let host = "api.crossref.org"

    private let session: URLSession
    private lazy var decoder: JSONDecoder = JSONDecoder()

    init(session: URLSession = .shared) {
        self.session = session
    }

    func makeURL(for doi: String) -> URL? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = Self.host
        components.path = "/works/" + doi
        if !Config.contactEmail.isEmpty {
            components.queryItems = [URLQueryItem(name: "mailto", value: Config.contactEmail)]
        }
        return components.url
    }

    func fetchWork(doi: String) async throws -> Work {
        guard let url = makeURL(for: doi) else {
            throw LookupError.malformedInput("This DOI contains characters that can't be sent.")
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        let agent = Config.contactEmail.isEmpty
            ? Config.userAgentName
            : "\(Config.userAgentName); mailto:\(Config.contactEmail)"
        request.setValue(agent, forHTTPHeaderField: "User-Agent")

        let result: (Data, URLResponse)
        do {
            result = try await session.data(for: request)
        } catch {
            throw LookupError.network
        }
        let (data, response) = result

        guard let http = response as? HTTPURLResponse else {
            throw LookupError.network
        }

        switch http.statusCode {
        case 200:
            break
        case 404:
            throw LookupError.notFound
        case 429:
            throw LookupError.rateLimited
        default:
            throw LookupError.serverError(http.statusCode)
        }

        do {
            return try decoder.decode(CrossrefResponse.self, from: data).message
        } catch {
            throw LookupError.decoding
        }
    }
}

struct StubLookupService: DOILookupService {
    func fetchWork(doi: String) async throws -> Work {
        try? await Task.sleep(nanoseconds: 400_000_000)
        guard doi.lowercased() == "10.1038/nature14539" else {
            throw LookupError.notFound
        }
        do {
            let data = Data(Self.sampleJSON.utf8)
            return try JSONDecoder().decode(CrossrefResponse.self, from: data).message
        } catch {
            throw LookupError.decoding
        }
    }

    static let sampleJSON = """
    {
      "status": "ok",
      "message": {
        "DOI": "10.1038/nature14539",
        "type": "journal-article",
        "title": ["Deep learning"],
        "container-title": ["Nature"],
        "author": [
          {"given": "Yann", "family": "LeCun", "sequence": "first"},
          {"given": "Yoshua", "family": "Bengio", "sequence": "additional"},
          {"given": "Geoffrey", "family": "Hinton", "sequence": "additional"}
        ],
        "issued": {"date-parts": [[2015, 5, 27]]},
        "volume": "521",
        "issue": "7553",
        "page": "436-444"
      }
    }
    """
}

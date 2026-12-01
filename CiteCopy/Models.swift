import Foundation

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

enum Route: Hashable {
    case preview
    case saved
    case detail(String)
}

struct FeedbackMessage {
    let text: String
    let isError: Bool
}

enum LookupError: LocalizedError {
    case malformedInput(String)
    case notFound
    case network
    case rateLimited
    case serverError(Int)
    case decoding
    case unsupportedType(String)
    case unsupportedAuthorCount(Int)
    case incompleteMetadata(String)

    var errorDescription: String? {
        switch self {
        case .malformedInput(let reason):
            return reason
        case .notFound:
            return "Crossref has no record for this DOI. Check it for typos."
        case .network:
            return "Couldn't reach Crossref. Check your internet connection and try again."
        case .rateLimited:
            return "Crossref is limiting requests right now. Wait a moment and retry."
        case .serverError(let code):
            return "Crossref had a problem (HTTP \(code)). Please retry shortly."
        case .decoding:
            return "Crossref returned data in an unexpected format."
        case .unsupportedType(let type):
            return "This record is a \"\(type)\". Version 1 supports journal articles only."
        case .unsupportedAuthorCount(let count):
            return "This article lists \(count) authors. Version 1 supports 1–20 individual authors."
        case .incompleteMetadata(let missing):
            return "Crossref metadata is missing \(missing), so a reference can't be built without guessing."
        }
    }

    var isRetryable: Bool {
        switch self {
        case .network, .rateLimited, .serverError: return true
        default: return false
        }
    }
}

struct CrossrefResponse: Codable {
    let status: String?
    let message: Work
}

struct Work: Codable {
    let doi: String
    let type: String
    let title: [String]?
    let containerTitle: [String]?
    let author: [Author]?
    let issued: IssuedDate?
    let volume: String?
    let issue: String?
    let page: String?
    let articleNumber: String?

    enum CodingKeys: String, CodingKey {
        case doi = "DOI"
        case type, title, author, issued, volume, issue, page
        case containerTitle = "container-title"
        case articleNumber = "article-number"
    }
}

struct Author: Codable {
    let given: String?
    let family: String?
    let name: String?
}

struct IssuedDate: Codable {
    let dateParts: [[Int?]]?

    enum CodingKeys: String, CodingKey {
        case dateParts = "date-parts"
    }
}

struct SavedReference: Identifiable, Hashable {
    let id: String
    var normalizedDOI: String
    var title: String
    var citationHead: String
    var citationItalic: String
    var citationTail: String
    var assignmentLabel: String
    var note: String?
    var createdAt: Date
    var updatedAt: Date

    var citationText: String { citationHead + citationItalic + citationTail }
}

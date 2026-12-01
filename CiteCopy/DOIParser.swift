import Foundation

enum DOIParser {
    static let allowedHosts: Set<String> = ["doi.org", "dx.doi.org", "www.doi.org"]

    static func normalize(_ raw: String) throws -> String {
        var text = raw.trimmed

        guard !text.isEmpty else {
            throw LookupError.malformedInput("Enter a DOI first, for example 10.1038/nature14539.")
        }

        if text.lowercased().hasPrefix("doi:") {
            text = String(text.dropFirst(4)).trimmed
        }
        if text.lowercased().hasPrefix("doi.org/") {
            text = "https://" + text
        }

        if text.contains("://") {
            guard let components = URLComponents(string: text),
                  let host = components.host?.lowercased(),
                  allowedHosts.contains(host) else {
                throw LookupError.malformedInput("Only doi.org links are accepted. Paste the DOI itself or a https://doi.org/... link.")
            }
            var path = components.path
            if path.hasPrefix("/") { path.removeFirst() }
            text = path
        }

        let pattern = #"^10\.\d{4,9}(\.\d+)*/\S+$"#
        guard text.range(of: pattern, options: .regularExpression) != nil else {
            throw LookupError.malformedInput("That doesn't look like a DOI. A DOI starts with 10. and contains a slash, e.g. 10.1038/nature14539.")
        }
        return text
    }
}

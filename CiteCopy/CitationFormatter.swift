import Foundation

struct FormattedCitation {
    let titleText: String
    let head: String
    let italic: String
    let tail: String
    let warnings: [String]

    var text: String { head + italic + tail }

    var summary: (text: String, warning: String?) {
        (text, warnings.isEmpty ? nil : warnings.joined(separator: " "))
    }
}

enum CitationFormatter {
    static let supportedAuthorCount = 1...20

    static func format(_ work: Work) throws -> FormattedCitation {
        guard work.type == "journal-article" else {
            throw LookupError.unsupportedType(work.type)
        }
        guard let rawTitle = work.title?.first, !clean(rawTitle).isEmpty else {
            throw LookupError.incompleteMetadata("the article title")
        }
        guard let rawJournal = work.containerTitle?.first, !clean(rawJournal).isEmpty else {
            throw LookupError.incompleteMetadata("the journal title")
        }
        guard let authors = work.author, !authors.isEmpty else {
            throw LookupError.incompleteMetadata("author names")
        }
        guard supportedAuthorCount.contains(authors.count) else {
            throw LookupError.unsupportedAuthorCount(authors.count)
        }

        var warnings: [String] = []

        var names: [String] = []
        var missingGiven = false
        for author in authors {
            guard let family = author.family?.trimmed, !family.isEmpty else {
                throw LookupError.incompleteMetadata("a personal author's family name (organization authors aren't supported in version 1)")
            }
            if let initials = initials(from: author.given) {
                names.append("\(family), \(initials)")
            } else {
                names.append(family)
                missingGiven = true
            }
        }
        if missingGiven {
            warnings.append("Some authors have no given name in Crossref, so no initials were added.")
        }

        let yearText: String
        if let year = year(of: work) {
            yearText = String(year)
        } else {
            yearText = "n.d."
            warnings.append("No publication year in Crossref; \"n.d.\" (no date) was used.")
        }

        let (sentenceTitle, changed) = sentenceCase(clean(rawTitle))
        if changed {
            warnings.append("Title capitalization was adjusted automatically. Check proper nouns before submitting.")
        }

        let authorText = ensurePeriod(joinAuthors(names))
        let titleSentence = endsWithTerminal(sentenceTitle) ? sentenceTitle : sentenceTitle + "."
        let journal = clean(rawJournal)

        let volume = work.volume?.trimmed.nonEmpty
        let issue = work.issue?.trimmed.nonEmpty
        let pages = (work.page?.trimmed.nonEmpty ?? work.articleNumber?.trimmed.nonEmpty)?
            .replacingOccurrences(of: "-", with: "–")

        let italic = volume != nil ? "\(journal), \(volume ?? "")" : journal

        var tail = ""
        if let issue = issue {
            tail += volume != nil ? "(\(issue))" : ", (\(issue))"
        }
        if let pages = pages {
            tail += ", \(pages)"
        }
        let doi = work.doi.trimmed
        tail += ". https://doi.org/\(doi)"

        let head = "\(authorText) (\(yearText)). \(titleSentence) "

        return FormattedCitation(titleText: sentenceTitle, head: head, italic: italic, tail: tail, warnings: warnings)
    }

    static func joinAuthors(_ names: [String]) -> String {
        guard names.count > 1, let last = names.last else { return names.first ?? "" }
        return names.dropLast().joined(separator: ", ") + ", & " + last
    }

    static func initials(from given: String?) -> String? {
        guard let given = given?.trimmed, !given.isEmpty else { return nil }
        let words = given.split(separator: " ").map(String.init)
        let converted = words.map { word -> String in
            word.split(separator: "-")
                .compactMap { $0.first }
                .map { "\($0.uppercased())." }
                .joined(separator: "-")
        }
        return converted.joined(separator: " ")
    }

    static func year(of work: Work) -> Int? {
        guard let parts = work.issued?.dateParts,
              let first = parts.first,
              let year = first.first.flatMap({ $0 }) else { return nil }
        return year
    }

    static func sentenceCase(_ title: String) -> (text: String, changed: Bool) {
        var changed = false
        var capitalizeNext = true
        var output: [String] = []

        for original in title.split(separator: " ").map(String.init) {
            var word = original
            let hasInnerUppercase = original.dropFirst().contains { $0.isUppercase }
            if !hasInnerUppercase {
                word = original.lowercased()
            }
            if capitalizeNext {
                word = word.prefix(1).uppercased() + String(word.dropFirst())
            } else if word != original {
                changed = true
            }
            capitalizeNext = original.hasSuffix(":")
            output.append(word)
        }
        return (output.joined(separator: " "), changed)
    }

    static func clean(_ text: String) -> String {
        text.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "&amp;", with: "&")
            .split(separator: " ")
            .joined(separator: " ")
            .trimmed
    }

    private static func ensurePeriod(_ text: String) -> String {
        text.hasSuffix(".") ? text : text + "."
    }

    private static func endsWithTerminal(_ text: String) -> Bool {
        guard let last = text.last else { return false }
        return ".?!".contains(last)
    }
}

private extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}

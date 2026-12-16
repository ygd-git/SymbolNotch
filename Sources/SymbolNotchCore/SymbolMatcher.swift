import Foundation

public struct SymbolMatcher: Sendable {
    public let entries: [SymbolEntry]
    public let maxFormulaLength: Int
    private let sql: SQLLookup
    private let nonSQL: [SymbolEntry]

    public init(entries: [SymbolEntry] = SymbolCatalog.builtIn, maxFormulaLength: Int = 40) {
        self.entries = entries
        sql = SQLLookup(entries: entries)
        nonSQL = entries.filter { $0.category != .sql }
        self.maxFormulaLength = maxFormulaLength
    }

    public func match(text: String, allowShortFormula: Bool = true, allowSQL: Bool = true) -> MatchResult? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.prefix(maxFormulaLength + 1).count <= maxFormulaLength else { return nil }

        // 1. Guardrails: ignore multiline text, URLs, and long paragraphs
        if trimmed.contains("\n") || trimmed.contains("\r") { return nil }
        let lower = trimmed.lowercased()
        if lower.contains("http://") || lower.contains("https://") || lower.contains("file://") {
            return nil
        }

        // 2. Exact single-symbol match (highest priority)
        if let exactEntry = exactEntryMatch(for: trimmed) {
            return MatchResult(
                sourceText: trimmed,
                isFormula: false,
                hits: [SymbolHit(entry: exactEntry)]
            )
        }

        // Match a whole SQL term or a bounded fragment, never scan arbitrary prose for ASCII words.
        if allowSQL, let entry = sql.match(trimmed, fragments: allowShortFormula) {
            return MatchResult(sourceText: trimmed, isFormula: false, hits: [SymbolHit(entry: entry)])
        }

        // 3. Exact concrete interval expression (e.g. "[00:00, 24:00)", "(1, 10]", "[D2, D3)")
        if let exactInterval = parseInterval(fromExact: trimmed) {
            return MatchResult(
                sourceText: trimmed,
                isFormula: false,
                hits: [SymbolHit(entry: SymbolCatalog.dynamicIntervalTemplate, intervalMeta: exactInterval)]
            )
        }

        // 4. Short formula extraction mode (e.g. "startTime ∈ D2", "∀ x ∈ list", "A ∩ B = ∅")
        guard allowShortFormula, trimmed.count <= maxFormulaLength else {
            return nil
        }

        var positionedHits: [(position: Int, hit: SymbolHit)] = []
        var seenIds = Set<String>()

        // 4a. Extract dynamic intervals inside short formulas
        for (pos, interval) in extractIntervals(in: trimmed) {
            let hit = SymbolHit(entry: SymbolCatalog.dynamicIntervalTemplate, intervalMeta: interval)
            if seenIds.insert(hit.id).inserted {
                positionedHits.append((pos, hit))
            }
        }

        // 4b. Extract known symbol tokens (skip generic interval templates already handled above)
        let formulaEntries = nonSQL.filter {
            !["[a, b]", "(a, b)", "[a, b)"].contains($0.symbol) && !sql.isOverride($0)
        }

        for entry in formulaEntries {
            var earliestIndex: Int?
            for token in entry.matchTokens where !token.isEmpty {
                // Skip ASCII-only tokens in short formula mode unless exact match,
                // avoiding noise from ordinary code expressions.
                if token.allSatisfy({ $0.isASCII }) && !entry.isCustom {
                    continue
                }
                if let range = trimmed.range(of: token) {
                    let offset = trimmed.distance(from: trimmed.startIndex, to: range.lowerBound)
                    if let current = earliestIndex {
                        earliestIndex = min(current, offset)
                    } else {
                        earliestIndex = offset
                    }
                }
            }
            if let pos = earliestIndex, seenIds.insert(entry.id).inserted {
                positionedHits.append((pos, SymbolHit(entry: entry)))
            }
        }

        guard !positionedHits.isEmpty else { return nil }
        positionedHits.sort { $0.position < $1.position }

        return MatchResult(
            sourceText: trimmed,
            isFormula: true,
            hits: positionedHits.map(\.hit)
        )
    }

    private func exactEntryMatch(for trimmed: String) -> SymbolEntry? {
        let normalized = trimmed.replacingOccurrences(of: " ", with: "")
        if normalized == "(a,b]" { return nil }
        for entry in nonSQL {
            if entry.symbol == trimmed {
                return entry
            }
            for token in entry.matchTokens {
                if token == trimmed || (!entry.isCustom && token.replacingOccurrences(of: " ", with: "") == normalized) {
                    return entry
                }
            }
        }
        return nil
    }

    private func parseInterval(fromExact text: String) -> IntervalMeta? {
        let matches = extractIntervals(in: text)
        guard matches.count == 1, matches[0].1.rawText == text else {
            return nil
        }
        return matches[0].1
    }

    private func extractIntervals(in text: String) -> [(Int, IntervalMeta)] {
        // Match exactly two comma-separated endpoints enclosed in () or []
        let pattern = #"([\[\(])\s*([^,\[\]\(\)"';=]+?)\s*,\s*([^,\[\]\(\)"';=]+?)\s*([\]\)])"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let nsText = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        var results: [(Int, IntervalMeta)] = []

        for match in matches {
            guard match.numberOfRanges == 5 else { continue }
            let raw = nsText.substring(with: match.range)
            let leftBracket = nsText.substring(with: match.range(at: 1))
            let leftRaw = nsText.substring(with: match.range(at: 2)).trimmingCharacters(in: .whitespaces)
            let rightRaw = nsText.substring(with: match.range(at: 3)).trimmingCharacters(in: .whitespaces)
            let rightBracket = nsText.substring(with: match.range(at: 4))

            guard isValidIntervalEndpoint(leftRaw), isValidIntervalEndpoint(rightRaw) else {
                continue
            }

            // Reject function calls like func(a, b) where an identifier immediately precedes '('
            if leftBracket == "(", match.range.location > 0 {
                let prefix = nsText.substring(to: match.range.location)
                // An IN list is not a mathematical open interval, including when SQL is disabled.
                if prefix.range(of: #"(?i)\b(?:IN|COALESCE|NULLIF)\s*$"#, options: .regularExpression) != nil { continue }
                let prevScalar = nsText.substring(with: NSRange(location: match.range.location - 1, length: 1))
                if prevScalar.range(of: #"[A-Za-z0-9_]"#, options: .regularExpression) != nil {
                    continue
                }
            }

            let meta = IntervalMeta(
                rawText: raw,
                leftValue: leftRaw,
                rightValue: rightRaw,
                leftClosed: leftBracket == "[",
                rightClosed: rightBracket == "]"
            )
            results.append((match.range.location, meta))
        }
        return results
    }

    private func isValidIntervalEndpoint(_ value: String) -> Bool {
        guard !value.isEmpty, value.count <= 16 else { return false }
        // Avoid matching natural prose clauses like "(foo bar baz, qux)"
        if value.components(separatedBy: .whitespaces).filter({ !$0.isEmpty }).count > 2 {
            return false
        }
        return true
    }
}

import Foundation

/// A bounded lookup, not a SQL parser. Never expand an arbitrary sentence or run the input.
struct SQLLookup: Sendable {
    private var index: [String: SymbolEntry] = [:]
    private static let keywords = Set(SQLCatalog.entries.map(\.symbol))
    private static let functions: Set<String> = [
        "COUNT", "SUM", "MIN", "MAX", "AVG", "NULLIF", "COALESCE", "RANK", "ROW_NUMBER", "DENSE_RANK"
    ]

    init(entries: [SymbolEntry]) {
        for entry in entries where entry.category == .sql || (entry.isCustom && Self.keywords.contains(entry.symbol)) {
            index[entry.symbol] = entry
            for token in entry.matchTokens where !entry.isCustom { index[token] = entry }
        }
    }

    func isOverride(_ entry: SymbolEntry) -> Bool {
        entry.isCustom && Self.keywords.contains(entry.symbol)
    }

    func match(_ text: String, fragments: Bool) -> SymbolEntry? {
        guard !index.isEmpty, text.first?.isLetter == true || text.first == "_",
              !text.contains(where: \.isNewline) else { return nil }
        let body = text.hasSuffix(";") ? text.dropLast() : text[...]
        let words = body.split(whereSeparator: \.isWhitespace).map(String.init)
        let phrase = words.joined(separator: " ")
        let upper = phrase.uppercased()
        if let exact = index[upper] { return exact }
        if let m = upper.wholeMatch(of: /([A-Z_]+) *\( *\)/), Self.functions.contains(String(m.1)) {
            return index[String(m.1)]
        }
        guard fragments else { return nil }
        if upper.hasPrefix("ORDER BY "), (3...4).contains(words.count), Self.column(words[2]),
           !["ASC", "DESC"].contains(words[2].uppercased()) {
            let key = words.count == 3 ? "ORDER BY" : words[3].uppercased()
            guard words.count == 3 || key == "ASC" || key == "DESC", let entry = index[key] else { return nil }
            return Self.sort(entry, field: words[2])
        }
        if let m = upper.wholeMatch(of: /(GROUP BY|PARTITION BY) (.+)/), Self.column(String(m.2)) {
            return index[String(m.1)]
        }
        if let m = upper.wholeMatch(of: /(LIMIT|OFFSET) [0-9]+/) { return index[String(m.1)] }
        if let m = upper.wholeMatch(of: /(.+?) (IS NULL|IS NOT NULL)/), Self.column(String(m.1)) {
            return index[String(m.2)]
        }
        if let m = upper.wholeMatch(of: /(.+?) (NOT IN|IN) *\( *-?[0-9]+(?: *, *-?[0-9]+)* *\)/), Self.column(String(m.1)) {
            return index[String(m.2)]
        }
        if let m = upper.wholeMatch(of: /(COUNT|SUM|MIN|MAX|AVG) *\( *(?:DISTINCT )?([A-Z_][A-Z0-9_.]*) *\)/), Self.column(String(m.2)) {
            return index[String(m.1)]
        }
        if upper.wholeMatch(of: /COUNT *\( *(?:\*|1) *\)/) != nil { return index["COUNT"] }
        if let m = upper.wholeMatch(of: /(COALESCE|NULLIF) *\( *([A-Z_][A-Z0-9_.]*) *, *([A-Z_][A-Z0-9_.]*|-?[0-9]+) *\)/),
           Self.column(String(m.2)), Self.column(String(m.3)) || Int(m.3) != nil { return index[String(m.1)] }
        return nil
    }

    private static func column(_ field: String) -> Bool {
        field.wholeMatch(of: /[A-Za-z_][A-Za-z0-9_]*(?:\.[A-Za-z_][A-Za-z0-9_]*)?/) != nil
    }

    private static func sort(_ entry: SymbolEntry, field: String) -> SymbolEntry {
        guard !entry.isCustom else { return entry }
        let desc = entry.symbol == "DESC", implicit = entry.symbol == "ORDER BY"
        let key = field.split(separator: ".").last?.lowercased() ?? ""
        let direction: String, example: String
        if ["price", "unitprice", "unit_price"].contains(key) {
            direction = desc ? "价格从高到低" : "价格从低到高"
            example = desc ? "80 元 → 50 元 → 20 元" : "20 元 → 50 元 → 80 元"
        } else if key.hasSuffix("time") || key.hasSuffix("date") || key.hasSuffix("_at") || ["createdat", "updatedat"].contains(key) {
            direction = desc ? "时间从晚到早" : "时间从早到晚"
            example = desc ? "18:00 → 12:00 → 09:00" : "09:00 → 12:00 → 18:00"
        } else {
            direction = desc ? "从大到小排列" : "从小到大排列"
            example = desc ? "80 → 50 → 20" : "20 → 50 → 80"
        }
        let rule = implicit ? "未写方向，默认升序（ASC）。" : (desc ? "降序（DESC）。" : "升序（ASC）。")
        return SymbolEntry(id: entry.id, symbol: entry.symbol, name: entry.name, reading: entry.reading,
            category: .sql, diagram: .sql, plainMeaning: "\(direction)。\(rule)",
            codeExample: "ORDER BY \(field)" + (implicit ? "" : " " + entry.symbol),
            businessExample: example, accentHex: entry.accentHex)
    }
}

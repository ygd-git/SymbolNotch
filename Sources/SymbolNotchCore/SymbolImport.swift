import Foundation

public struct ImportRow: Sendable {
    public let line: Int
    public let entry: SymbolEntry?
    public let error: String?
}

public enum SymbolImport {
    private enum Column {
        case symbol, name, reading, meaning, code, business, color, aliases, diagram

        init?(_ label: String) {
            switch label.lowercased().filter({ !$0.isWhitespace && !"_-".contains($0) }) {
            case "符号", "symbol": self = .symbol
            case "名称", "名字", "名称/读作", "name": self = .name
            case "读作", "读音", "读法", "reading", "pronunciation": self = .reading
            case "含义", "释义", "解释", "意义", "meaning", "plainmeaning", "definition": self = .meaning
            case "示例", "举例", "例子", "代码", "代码示例", "代码举例", "代码/业务举例", "代码/业务示例", "example", "code", "codeexample",
                "code/businessexample":
                self = .code
            case "业务示例", "业务举例", "businessexample": self = .business
            case "颜色", "accenthex", "color": self = .color
            case "别名", "alias", "aliases", "matchtokens": self = .aliases
            case "图示", "diagram": self = .diagram
            default: return nil
            }
        }
    }

    private static func trim(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }

    public static func parse(_ text: String) -> [ImportRow] {
        let source = text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
        let lines = source.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
        guard let first = lines.first(where: { !trim(String($0)).isEmpty }) else { return [] }
        let head = trim(String(first))
        if head.hasPrefix("[")
            && (head == "[" || trim(source).hasSuffix("]")
                || head.dropFirst().first(where: { !$0.isWhitespace }) == "{")
        {
            return json(source)
        }
        let markdown =
            !first.contains("\t")
            && (head.hasPrefix("```") || (head.hasPrefix("|") && head.filter { $0 == "|" }.count >= 3)
                || (!head.contains(",") && head.filter { $0 == "|" }.count >= 2))
        var columns: [Column?] = [.symbol, .name, .meaning, .code]
        var firstRecord = true
        var rows: [ImportRow] = []
        func record(_ line: Int, _ cells: [String], _ error: String? = nil) {
            if let error {
                rows.append(ImportRow(line: line, entry: nil, error: error))
                return
            }
            if firstRecord {
                firstRecord = false
                let labels = cells.map(Column.init)
                if labels.contains(.symbol) && labels.compactMap({ $0 }).count >= 2 {
                    columns = labels
                    return
                }
            }
            var fields: [Column: String] = [:]
            for (column, cell) in zip(columns, cells) {
                if let column { fields[column] = cell }
            }
            let aliases = (fields[.aliases] ?? "").components(separatedBy: CharacterSet(charactersIn: ",;，；"))
            // 同一格内的多个符号各自参与冲突检查，不能把 ⊆ 当作 ⊂ 的别名。
            let raw = fields[.symbol] ?? ""
            let symbols =
                markdown
                ? raw.replacingOccurrences(of: "`/`", with: "` / `").components(separatedBy: " / ").map(cleanCell)
                : [raw]
            for symbol in symbols {
                fields[.symbol] = symbol
                rows.append(row(line, fields, aliases, readingAsName: !columns.contains(.name)))
            }
        }
        if markdown {
            for (index, raw) in lines.enumerated() {
                let s = trim(String(raw))
                guard !s.isEmpty, !s.hasPrefix("```") else { continue }
                let cells = markdownCells(s)
                if cells.count > 1 && cells.allSatisfy({ $0.contains("-") && $0.allSatisfy { "-:".contains($0) } })
                {
                    continue
                }
                record(index + 1, cells)
            }
        } else {
            delimited(source, separator: first.contains("\t") ? "\t" : ",", emit: record)
        }
        return rows
    }

    private static func row(
        _ line: Int, _ fields: [Column: String], _ aliases: [String],
        readingAsName: Bool = false
    ) -> ImportRow {
        func failure(_ message: String) -> ImportRow { ImportRow(line: line, entry: nil, error: message) }
        let symbol = fields[.symbol] ?? ""
        let name = fields[.name] ?? (readingAsName ? fields[.reading] : nil) ?? ""
        let meaning = fields[.meaning] ?? ""
        guard !symbol.isEmpty else { return failure("缺少符号") }
        guard !name.isEmpty else { return failure("缺少名称") }
        guard !meaning.isEmpty else { return failure("缺少释义") }
        let kind = fields[.diagram] ?? ""
        guard let diagram = DiagramKind(rawValue: kind.isEmpty ? DiagramKind.customBadge.rawValue : kind) else {
            return failure("未知图示：\(kind)")
        }
        var seen = Set<String>()
        let tokens = ([symbol] + aliases).map(trim).filter { !$0.isEmpty && seen.insert($0).inserted }
        let code = fields[.code] ?? ""
        let entry = SymbolEntry(
            id: "import-\(line)-\(symbol)", symbol: symbol, matchTokens: tokens,
            name: name, reading: fields[.reading] ?? "自定义符号", category: .custom, diagram: diagram,
            plainMeaning: meaning, codeExample: code, businessExample: fields[.business] ?? code,
            accentHex: fields[.color] ?? "#38BDF8", isCustom: true)
        if let message = CustomSymbolStore.validationError(entry) { return failure(message) }
        return ImportRow(line: line, entry: entry, error: nil)
    }

    private static func json(_ source: String) -> [ImportRow] {
        guard let array = try? JSONSerialization.jsonObject(with: Data(source.utf8)) as? [Any] else {
            return [ImportRow(line: 1, entry: nil, error: "JSON 数组格式错误")]
        }
        return array.enumerated().map { index, item in
            let line = index + 1  // JSON 以数组项序号定位，避免受缩进影响。
            guard let object = item as? [String: Any] else {
                return ImportRow(line: line, entry: nil, error: "应为 JSON 对象")
            }
            var fields: [Column: String] = [:]
            var aliases: [String] = []
            for (key, value) in object {
                guard let column = Column(key), !(value is NSNull) else { continue }
                if column == .aliases, let list = value as? [String] {
                    aliases = list
                } else if column != .aliases, let string = value as? String {
                    fields[column] = trim(string)
                } else {
                    return ImportRow(line: line, entry: nil, error: "\(key) 类型错误")
                }
            }
            return row(line, fields, aliases)
        }
    }

    private static func cleanCell(_ text: String) -> String {
        var s = trim(text)
        for mark in ["**", "__", "`"] where s.count > 2 * mark.count && s.hasPrefix(mark) && s.hasSuffix(mark) {
            if mark == "`", s.dropFirst().dropLast().contains("`") { continue }
            s = trim(String(s.dropFirst(mark.count).dropLast(mark.count)))
        }
        return s
    }

    private static func markdownCells(_ text: String) -> [String] {
        var cells: [String] = []
        var field = ""
        var code = false
        for c in text {
            if c == "|", field.last == "\\" {
                field.removeLast()
                field.append(c)
            } else if c == "|", !code {
                cells.append(cleanCell(field))
                field = ""
            } else {
                if c == "`" { code.toggle() }
                field.append(c)
            }
        }
        if !field.isEmpty || !text.hasSuffix("|") { cells.append(cleanCell(field)) }
        if text.hasPrefix("|"), !cells.isEmpty { cells.removeFirst() }
        return cells
    }

    // CSV 和 Excel TSV 共用引号规则；跨行字段的预览位置始终指向记录首行。
    private static func delimited(_ text: String, separator: Character, emit: (Int, [String], String?) -> Void) {
        enum State { case plain, quoted, closed }
        var state = State.plain
        var line = 1
        var start = 1
        var invalid = false
        var cells: [String] = []
        var field = ""
        func finish() {
            if !cells.isEmpty || !trim(field).isEmpty || state != .plain {
                cells.append(trim(field))
                emit(start, cells, state == .quoted ? "引号未闭合" : (invalid ? "引号后有多余字符" : nil))
            }
            cells = []
            field = ""
            state = .plain
            invalid = false
            start = line + 1
        }
        for c in text {
            if state == .quoted {
                if c == "\"" { state = .closed } else { field.append(c.isNewline ? "\n" : c) }
            } else if c.isNewline {
                finish()
            } else if c == separator {
                cells.append(trim(field))
                field = ""
                state = .plain
            } else if c == "\"", state == .closed {
                field.append(c)
                state = .quoted
            } else if state == .closed {
                if !c.isWhitespace { invalid = true }
            } else if c == "\"", field.isEmpty {
                state = .quoted
            } else {
                field.append(c)
            }
            if c.isNewline { line += 1 }
        }
        finish()
    }
}

import Foundation

public struct CustomSymbolDTO: Codable, Sendable {
    public let symbol: String
    public let name: String
    public let reading: String?
    public let plainMeaning: String
    public let codeExample: String
    public let businessExample: String?
    public let accentHex: String?
    public let aliases: [String]?
    public let diagram: DiagramKind?
}

public struct CustomSymbolLoadResult: Sendable {
    public let entries: [SymbolEntry]
    public let errorMessage: String?

    public init(entries: [SymbolEntry], errorMessage: String? = nil) {
        self.entries = entries
        self.errorMessage = errorMessage
    }
}

public enum CustomSymbolStore {
    public static var defaultConfigURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/SymbolNotch/custom-symbols.json")
    }

    public static let sampleTemplateJSON = """
        [
          {
            "symbol": "∧",
            "name": "逻辑与 (AND)",
            "reading": "读作「且 / 与」",
            "plainMeaning": "左右两个条件必须同时成立，结果才为真。",
            "codeExample": "condA && condB",
            "businessExample": "已实名 ∧ 未冻结（同时满足才放行）",
            "accentHex": "#38BDF8"
          },
          {
            "symbol": "∨",
            "name": "逻辑或 (OR)",
            "reading": "读作「或」",
            "plainMeaning": "左右条件只要有一个成立，结果就为真。",
            "codeExample": "condA || condB",
            "businessExample": "白名单 ∨ VIP（满足其一即跳过限流）",
            "accentHex": "#22D3EE"
          }
        ]
        """

    public static func ensureTemplateFile(at url: URL = defaultConfigURL) throws {
        let dir = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if !FileManager.default.fileExists(atPath: url.path) {
            try "[]".write(to: url, atomically: true, encoding: .utf8)
        }
    }

    public static func load(from url: URL = defaultConfigURL) -> CustomSymbolLoadResult {
        guard FileManager.default.fileExists(atPath: url.path) else {
            return CustomSymbolLoadResult(entries: [], errorMessage: nil)
        }
        do {
            let data = try Data(contentsOf: url)
            return decode(data: data)
        } catch {
            return CustomSymbolLoadResult(entries: [], errorMessage: "读取自定义词库失败：\(error.localizedDescription)")
        }
    }

    public static func decode(data: Data) -> CustomSymbolLoadResult {
        do {
            let decoded = try JSONDecoder().decode([CustomSymbolDTO].self, from: data)
            let entries: [SymbolEntry] = decoded.map { dto in
                let sym = dto.symbol.trimmingCharacters(in: .whitespacesAndNewlines)
                let base = SymbolCatalog.builtIn.first { $0.symbol == sym }
                var tokens = [sym]
                if let aliases = dto.aliases {
                    tokens.append(contentsOf: aliases.filter { !$0.isEmpty })
                }
                return SymbolEntry(
                    id: "custom-\(sym)",
                    symbol: sym,
                    matchTokens: tokens,
                    name: dto.name,
                    reading: dto.reading ?? "自定义符号",
                    category: .custom,
                    diagram: dto.diagram ?? base?.diagram ?? .customBadge,
                    plainMeaning: dto.plainMeaning,
                    codeExample: dto.codeExample,
                    businessExample: dto.businessExample ?? "",
                    accentHex: dto.accentHex ?? "#38BDF8",
                    isCustom: true
                )
            }
            if entries.contains(where: { $0.symbol.isEmpty }) || Set(entries.map(\.symbol)).count != entries.count
            {
                return .init(entries: [], errorMessage: "词库存在空白或重复符号，请先检查原文件。")
            }
            return CustomSymbolLoadResult(entries: entries, errorMessage: nil)
        } catch {
            return CustomSymbolLoadResult(entries: [], errorMessage: "JSON 格式解析失败：\(error.localizedDescription)")
        }
    }

    public static func mergedCatalog(customEntries: [SymbolEntry]) -> [SymbolEntry] {
        var result = SymbolCatalog.builtIn
        var indices = Dictionary(uniqueKeysWithValues: result.enumerated().map { ($0.element.symbol, $0.offset) })
        for item in customEntries {
            if let existingIndex = indices[item.symbol] {
                result[existingIndex] = item
            } else {
                indices[item.symbol] = result.count
                result.append(item)
            }
        }
        return result
    }
}

public struct LibraryIssue: LocalizedError, Sendable {
    public let errorDescription: String?
    public init(_ message: String) { errorDescription = message }
}

extension CustomSymbolStore {
    public static func validationError(_ entry: SymbolEntry) -> String? {
        let required = [entry.symbol, entry.name, entry.plainMeaning]
        if required.contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            return "请填写符号、名称和含义"
        }
        if entry.matchTokens.contains(where: {
            $0.count > 40 || $0.contains(where: \.isNewline) || $0.trimmingCharacters(in: .whitespaces).isEmpty
        }) {
            return "符号和别名须为 1–40 个字符，不能换行"
        }
        guard entry.accentHex.range(of: "^#?[a-fA-F0-9]{6}$", options: .regularExpression) != nil else {
            return "请使用 #RRGGBB 颜色"
        }
        return nil
    }

    public static func encode(_ entries: [SymbolEntry]) throws -> Data {
        let dtos = entries.map { e in
            CustomSymbolDTO(
                symbol: e.symbol, name: e.name, reading: e.reading,
                plainMeaning: e.plainMeaning, codeExample: e.codeExample,
                businessExample: e.businessExample, accentHex: e.accentHex,
                aliases: e.matchTokens.filter { $0 != e.symbol }, diagram: e.diagram)
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(dtos)
    }

    /// Compare against the snapshot used by the UI; never silently replace external edits.
    public static func save(
        _ entries: [SymbolEntry], replacing snapshot: [SymbolEntry], at url: URL = defaultConfigURL
    ) throws {
        let current = load(from: url)
        if let problem = current.errorMessage { throw LibraryIssue(problem) }
        guard current.entries == snapshot else { throw LibraryIssue("词库已在其他地方更改，请重载后再试。") }
        guard entries.allSatisfy(\.isCustom), Set(entries.map(\.symbol)).count == entries.count else {
            throw LibraryIssue("不能写入重复符号或修改系统词库。")
        }
        let data = try encode(entries)
        guard decode(data: data).errorMessage == nil else { throw LibraryIssue("保存前校验失败，未更改词库。") }
        let fs = FileManager.default
        try fs.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if fs.fileExists(atPath: url.path) {
            let old = try Data(contentsOf: url)
            try old.write(to: url.appendingPathExtension("bak"), options: .atomic)
        }
        try data.write(to: url, options: .atomic)
    }
}

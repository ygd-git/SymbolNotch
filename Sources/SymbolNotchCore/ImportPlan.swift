import Foundation

public struct ImportPlan {
    public struct Item: Identifiable {
        public let id: Int
        public let row: ImportRow
        public let issue: String?
        public let duplicate: Bool
        public let included: Bool
        public var status: String { issue ?? (duplicate ? (included ? "覆盖" : "跳过重复") : "新增") }
    }
    public let items: [Item]
    public var changes: [SymbolEntry] { items.filter(\.included).compactMap(\.row.entry) }
    public init(rows: [ImportRow], catalog: [SymbolEntry], overwrite: Bool) {
        var symbols = Set<String>()
        var owners: [String: String] = [:]
        for entry in catalog {
            for key in entry.matchTokens { owners[key] = entry.symbol }
        }
        let existing = Set(catalog.map(\.symbol))
        var result: [Item] = []
        for (i, row) in rows.enumerated() {
            var issue = row.error
            var duplicate = false
            if let entry = row.entry {
                duplicate = existing.contains(entry.symbol)
                issue = issue ?? CustomSymbolStore.validationError(entry)
                if issue == nil, symbols.contains(entry.symbol) { issue = "批次内重复，保留首条" }
                if issue == nil,
                    let key = entry.matchTokens.first(where: { owners[$0] != nil && owners[$0] != entry.symbol })
                {
                    issue = "与已有符号或别名冲突：\(key)"
                }
                if issue == nil {
                    symbols.insert(entry.symbol)
                    if !duplicate || overwrite { for key in entry.matchTokens { owners[key] = entry.symbol } }
                }
            } else {
                issue = issue ?? "无法识别此行"
            }
            result.append(
                Item(
                    id: i, row: row, issue: issue, duplicate: duplicate,
                    included: issue == nil && (!duplicate || overwrite)))
        }
        items = result
    }
}

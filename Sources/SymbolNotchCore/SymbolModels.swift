import Foundation

public enum SymbolCategory: String, Codable, CaseIterable, Sendable {
    case setTheory = "集合"
    case quantifier = "量词"
    case logic = "逻辑"
    case comparison = "比较"
    case aggregate = "聚合与区间"
    case sql = "SQL"
    case custom = "自定义"
}

public enum DiagramKind: String, Codable, CaseIterable, Sendable {
    case belongs
    case notBelongs
    case properSubset
    case subset
    case properSuperset
    case superset
    case containsElement
    case notContainsElement
    case union
    case intersection
    case emptySet
    case forAll
    case exists
    case logicalAnd
    case logicalOr
    case logicalNot
    case implies
    case mapsTo
    case iff
    case notEqual
    case lessOrEqual
    case greaterOrEqual
    case approx
    case sum
    case closedInterval
    case openInterval
    case halfOpenInterval
    case dynamicInterval
    case sql
    case customBadge

    public var title: String {
        switch self {
        case .belongs: "属于"
        case .notBelongs: "不属于"
        case .properSubset: "真子集"
        case .subset: "子集"
        case .properSuperset: "真超集"
        case .superset: "超集"
        case .containsElement: "含有元素"
        case .notContainsElement: "不含元素"
        case .union: "并集"
        case .intersection: "交集"
        case .emptySet: "空集"
        case .forAll: "全称量词"
        case .exists: "存在量词"
        case .logicalAnd: "逻辑与"
        case .logicalOr: "逻辑或"
        case .logicalNot: "逻辑非"
        case .implies: "推出"
        case .mapsTo: "映射"
        case .iff: "等价"
        case .notEqual: "不等于"
        case .lessOrEqual: "小于等于"
        case .greaterOrEqual: "大于等于"
        case .approx: "约等于"
        case .sum: "求和"
        case .closedInterval: "闭区间"
        case .openInterval: "开区间"
        case .halfOpenInterval: "半开区间"
        case .dynamicInterval: "动态区间"
        case .sql: "SQL 数据图解"
        case .customBadge: "自定义徽章"
        }
    }
}

public struct IntervalMeta: Equatable, Hashable, Sendable {
    public let rawText: String
    public let leftValue: String
    public let rightValue: String
    public let leftClosed: Bool
    public let rightClosed: Bool

    public init(
        rawText: String,
        leftValue: String,
        rightValue: String,
        leftClosed: Bool,
        rightClosed: Bool
    ) {
        self.rawText = rawText
        self.leftValue = leftValue
        self.rightValue = rightValue
        self.leftClosed = leftClosed
        self.rightClosed = rightClosed
    }

    public var intervalTypeName: String {
        switch (leftClosed, rightClosed) {
        case (true, true): return "闭区间"
        case (false, false): return "开区间"
        case (true, false): return "左闭右开区间"
        case (false, true): return "左开右闭区间"
        }
    }

    public var dynamicMeaning: String {
        let leftRule = leftClosed ? "包含起点 \(leftValue)（>=）" : "不含起点 \(leftValue)（>）"
        let rightRule = rightClosed ? "包含终点 \(rightValue)（<=）" : "不含终点 \(rightValue)（<）"
        return "\(leftRule)，\(rightRule)。"
    }

    public var dynamicCodeExample: String {
        let leftOp = leftClosed ? ">=" : ">"
        let rightOp = rightClosed ? "<=" : "<"
        return "x \(leftOp) \(leftValue) && x \(rightOp) \(rightValue)"
    }
}

public struct SymbolEntry: Identifiable, Equatable, Hashable, Codable, Sendable {
    public let id: String
    public let symbol: String
    public let matchTokens: [String]
    public let name: String
    public let reading: String
    public let category: SymbolCategory
    public let diagram: DiagramKind
    public let plainMeaning: String
    public let codeExample: String
    public let businessExample: String
    public let accentHex: String
    public let isCustom: Bool

    public init(
        id: String,
        symbol: String,
        matchTokens: [String]? = nil,
        name: String,
        reading: String,
        category: SymbolCategory,
        diagram: DiagramKind,
        plainMeaning: String,
        codeExample: String,
        businessExample: String,
        accentHex: String,
        isCustom: Bool = false
    ) {
        self.id = id
        self.symbol = symbol
        self.matchTokens = matchTokens ?? [symbol]
        self.name = name
        self.reading = reading
        self.category = category
        self.diagram = diagram
        self.plainMeaning = plainMeaning
        self.codeExample = codeExample
        self.businessExample = businessExample
        self.accentHex = accentHex
        self.isCustom = isCustom
    }
}

public struct SymbolHit: Identifiable, Equatable, Hashable, Sendable {
    public let id: String
    public let entry: SymbolEntry
    public let intervalMeta: IntervalMeta?

    public init(entry: SymbolEntry, intervalMeta: IntervalMeta? = nil) {
        self.entry = entry
        self.intervalMeta = intervalMeta
        if let meta = intervalMeta {
            self.id = "\(entry.id):\(meta.rawText)"
        } else {
            self.id = entry.id
        }
    }

    public var displaySymbol: String {
        intervalMeta?.rawText ?? entry.symbol
    }

    public var displayName: String {
        intervalMeta?.intervalTypeName ?? entry.name
    }

    public var displayMeaning: String {
        intervalMeta?.dynamicMeaning ?? entry.plainMeaning
    }

    public var displayCodeExample: String {
        intervalMeta?.dynamicCodeExample ?? entry.codeExample
    }
}

public struct MatchResult: Equatable, Sendable {
    public let sourceText: String
    public let isFormula: Bool
    public let hits: [SymbolHit]

    public init(sourceText: String, isFormula: Bool, hits: [SymbolHit]) {
        self.sourceText = sourceText
        self.isFormula = isFormula
        self.hits = hits
    }
}

import Foundation
import Testing
import SymbolNotchCore

@Suite("集合逆关系与逻辑运算")
struct ExtraSymbolTests {
    @Test("单符号匹配不依赖短公式开关")
    func exactMatches() throws {
        let matcher = SymbolMatcher()
        let samples: [(String, DiagramKind, SymbolCategory)] = [
            ("⊃", .properSuperset, .setTheory), ("⊇", .superset, .setTheory),
            ("∋", .containsElement, .setTheory), ("∌", .notContainsElement, .setTheory),
            ("∧", .logicalAnd, .logic), ("∨", .logicalOr, .logic), ("¬", .logicalNot, .logic)
        ]
        for (symbol, diagram, category) in samples {
            let result = try #require(matcher.match(text: " \(symbol) ", allowShortFormula: false))
            #expect(!result.isFormula)
            #expect(result.hits.map(\.displaySymbol) == [symbol])
            let entry = try #require(result.hits.first?.entry)
            #expect(entry.diagram == diagram)
            #expect(entry.category == category)
            #expect(!entry.isCustom)
        }
    }

    @Test("集合包含与元素归属不混淆，逻辑运算按出现顺序去重")
    func formulas() {
        let matcher = SymbolMatcher()
        let sets = matcher.match(text: "A ⊃ B ∧ B ∋ x ∧ A ⊇ B")
        #expect(sets?.hits.map(\.entry.diagram) == [.properSuperset, .logicalAnd, .containsElement, .superset])
        let elements = matcher.match(text: "A ∌ x ∨ ¬P")
        #expect(elements?.hits.map(\.entry.diagram) == [.notContainsElement, .logicalOr, .logicalNot])
        #expect(matcher.match(text: "!a && b || c") == nil)
    }

    @Test("所有图解都有独立标题，自定义词条可保存并复用任意模板")
    func customTemplates() throws {
        let titles = DiagramKind.allCases.map(\.title)
        #expect(Set(titles).count == titles.count)
        #expect(!titles.contains(""))
        for kind in DiagramKind.allCases {
            let entry = SymbolEntry(id: "custom", symbol: "★", name: "星标", reading: "星标",
                                    category: .custom, diagram: kind, plainMeaning: "已收藏",
                                    codeExample: "starred", businessExample: "标记收藏",
                                    accentHex: "#38BDF8", isCustom: true)
            let data = try JSONEncoder().encode(entry)
            let decoded = try JSONDecoder().decode(SymbolEntry.self, from: data)
            let hit = try #require(SymbolMatcher(entries: [decoded]).match(text: "★")?.hits.first)
            #expect(hit.entry == entry)
            #expect(hit.displaySymbol == "★")
            #expect(hit.displayName == "星标")
        }
    }
}

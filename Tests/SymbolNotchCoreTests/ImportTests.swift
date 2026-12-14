import SymbolNotchCore
import Testing

@Suite("符号导入")
struct ImportTests {
    @Test func markdown() {
        let rows = SymbolImport.parse(
            #"""
            | 符号 | 读作 | 含义 | 代码/业务举例 |
            | :---: | --- | --- | ---: |
            | **`∈`** | 属于 | 是集合的元素 | `x ∈ A` |
            | **`⊂` / `⊆`** | 包含于 | 集合关系 | A \| B |
            | **`\|`** | 或 | 按位或 | `a | b` |
            """#)
        #expect(rows.map(\.line) == [3, 4, 4, 5])
        let entries = rows.compactMap(\.entry)
        #expect(entries.map(\.matchTokens) == [["∈"], ["⊂"], ["⊆"], ["|"]])
        #expect(entries.first?.name == "属于")
        #expect(entries.first?.reading == "属于")
        #expect(entries.map(\.codeExample) == ["x ∈ A", "A | B", "A | B", "a | b"])
    }

    @Test func csv() {
        let rows = SymbolImport.parse(
            "\u{FEFF}name,symbol,plainMeaning,codeExample\r\n或,∨,\"甲,乙\",\"a ||\r\n\"\"b\"\"\"\r\n,∩,交集,\r\n并,∪,并集\r\n"
        )
        #expect(rows.map(\.line) == [2, 4, 5])
        #expect(rows.first?.entry?.plainMeaning == "甲,乙")
        #expect(rows.first?.entry?.codeExample == "a ||\n\"b\"")
        #expect(rows.compactMap(\.error).count == 1)
        #expect(rows.last?.entry?.codeExample == "")
    }

    @Test func spreadsheet() {
        let rows = SymbolImport.parse("\n÷\t除\t除法\t\"a\tb\"\n\t缺符号\tx\n=\t等于\t\n")
        #expect(rows.map(\.line) == [2, 3, 4])
        #expect(rows.first?.entry?.codeExample == "a\tb")
        #expect(rows.compactMap(\.error).count == 2)
        let data = SymbolImport.parse("符号\t名称\t读作\t释义\t别名\n≥\t大于等于\t不小于\t下界\t>=;≥;>=")
        #expect(data.first?.entry?.matchTokens == ["≥", ">="])
        #expect(data.first?.entry?.name == "大于等于")
        #expect(data.first?.entry?.reading == "不小于")
    }

    @Test func json() {
        let legacy = SymbolImport.parse(CustomSymbolStore.sampleTemplateJSON)
        #expect(legacy.compactMap(\.entry).map(\.diagram) == [.customBadge, .customBadge])
        #expect(legacy.first?.entry?.accentHex == "#38BDF8")
        let rows = SymbolImport.parse(
            #"""
            [
              {"symbol":"∈","name":"属于","plainMeaning":"成员","diagram":"belongs","aliases":["in"]},
              {"symbol":"X","name":"X","plainMeaning":"X","diagram":"unknown"},
              42,
              {"symbol":"X","name":"X","plainMeaning":"X","aliases":123},
              {"symbol":"Y","name":"Y","plainMeaning":"Y","accentHex":"bad"},
              {"symbol":"∑","name":"求和","meaning":"总和"}
            ]
            """#)
        #expect(rows.first?.entry?.diagram == .belongs)
        #expect(rows.first?.entry?.matchTokens == ["∈", "in"])
        #expect(rows.filter { $0.error != nil }.map(\.line) == [2, 3, 4, 5])
        #expect(rows.last?.entry?.matchTokens == ["∑"])
    }

    @Test func malformed() {
        #expect(SymbolImport.parse("  \n\t").isEmpty)
        #expect(SymbolImport.parse("[{} broken]").first?.error != nil)
        #expect(SymbolImport.parse("∈,属于,\"未闭合").first?.error != nil)
        #expect(SymbolImport.parse("symbol,name,meaning\n∈,,成员").first?.entry == nil)
        #expect(SymbolImport.parse("∨,或,逻辑或,a || b").first?.entry?.codeExample == "a || b")
    }
}

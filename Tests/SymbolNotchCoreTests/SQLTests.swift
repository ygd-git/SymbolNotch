import Foundation
import Testing
@testable import SymbolNotchCore

@Suite("SQL 速查")
struct SQLTests {
    let matcher = SymbolMatcher()

    @Test("完整关键词不受大小写、空格和短公式开关影响")
    func keywords() {
        for (text, key) in [("order   By", "ORDER BY"), (" aSc ", "ASC"), ("desc", "DESC"),
                            ("LEFT\touter join", "LEFT JOIN"), ("join", "INNER JOIN"),
                            ("UNION all;", "UNION ALL"), ("dense_rank()", "DENSE_RANK")] {
            let result = matcher.match(text: text, allowShortFormula: false)
            #expect(result?.hits.map(\.displaySymbol) == [key], "\(text)")
            #expect(result?.isFormula == false)
        }
    }

    @Test("排序只产生一张卡，保留字段并区分方向、省略方向与日期")
    func ordering() throws {
        for (text, symbol, words) in [("order by price desc", "DESC", "从高到低"),
            ("ORDER  BY t.created_at AsC;", "ASC", "从早到晚"),
            ("order by price", "ORDER BY", "默认"), ("ORDER BY score ASC", "ASC", "从小到大")] {
            let result = try #require(matcher.match(text: text))
            #expect(result.hits.map(\.displaySymbol) == [symbol])
            #expect(result.hits[0].displayMeaning.contains(words))
            #expect(result.hits[0].displayCodeExample.contains(text.split(separator: " ")[2]))
            #expect(matcher.match(text: text, allowShortFormula: false) == nil)
        }
    }

    @Test("短 SQL 片段与函数只匹配整段，不拆成数学区间")
    func fragments() {
        for (text, key) in [("count(*)", "COUNT"), ("COUNT(DISTINCT id)", "COUNT"), ("AVG(t.price)", "AVG"),
             ("group by city", "GROUP BY"), ("PARTITION BY user_id", "PARTITION BY"),
             ("LIMIT 10", "LIMIT"), ("offset 20", "OFFSET"), ("total IS NOT NULL", "IS NOT NULL"),
             ("price IS NULL", "IS NULL"), ("status IN (1, 2)", "IN"), ("COALESCE(amount, 0)", "COALESCE")] {
            #expect(matcher.match(text: text)?.hits.map(\.displaySymbol) == [key], "\(text)")
        }
    }

    @Test("不在散文、标识符和长语句中抓取 SQL")
    func noise() {
        for text in ["cascade", "description", "ascend", "orderBy", "ORDERBY", "de sc", "order by price downhill",
                     "Please select one", "hello where are you", "https://demo/desc", "order\nby price asc",
                     "select * from demo order by price", "let count = 2", "SUMx(price)", "AVG(*)", "order by price; drop", "order by " + String(repeating: "p", count: 32)] {
            #expect(matcher.match(text: text) == nil, "\(text)")
        }
        #expect(matcher.match(text: "A ∪ B")?.hits.map(\.entry.id) == ["union"])
        #expect(matcher.match(text: "有效 ⇔ SUM(数量) > 0")?.hits.map(\.entry.id) == ["iff"])
        #expect(SymbolMatcher(entries: []).match(text: "DESC") == nil)
    }

    @Test("所有词条与别名可查、图解有输入输出、ID 唯一")
    func catalog() throws {
        let all = SymbolCatalog.builtIn
        #expect(all.count == 67)
        #expect(SQLCatalog.entries.count == 40)
        #expect(Set(all.map(\.id)).count == all.count)
        #expect(Set(all.map(\.symbol)).count == all.count)
        for entry in SQLCatalog.entries {
            #expect(entry.diagram == .sql && entry.category == .sql)
            #expect(CustomSymbolStore.validationError(entry) == nil)
            for token in entry.matchTokens {
                let match = matcher.match(text: token.lowercased())
                #expect(match?.hits.map(\.entry.id) == [entry.id], "\(token)")
            }
            let data = try #require(SQLCatalog.example(for: entry.id))
            #expect((1...4).contains(data.input.count) && (1...4).contains(data.output.count))
            #expect(!data.label.isEmpty)
        }
        #expect(SQLCatalog.example(for: "sql-desc")?.output == ["80", "50", "20"])
        #expect(SQLCatalog.example(for: "sql-asc")?.output == ["20", "50", "80"])
        #expect(SQLCatalog.example(for: "sql-rank")?.output == ["1", "1", "3"])
        #expect(SQLCatalog.example(for: "sql-dense-rank")?.output == ["1", "1", "2"])
    }

    @Test("SQL 开关与数学符号、个人词条隔离")
    func switchesAndOverrides() {
        for text in ["DESC", "order by price", "id IN (1,2)", "COALESCE (x, 0)", "count(*)"] {
            #expect(matcher.match(text: text, allowSQL: false) == nil, "\(text)")
        }
        #expect(matcher.match(text: "A ∩ B", allowSQL: false)?.hits.first?.entry.id == "intersection")
        let source = #"[{"symbol":"DESC","name":"自定义降序","plainMeaning":"个人定义","codeExample":"desc"}]"#
        let decoded = CustomSymbolStore.decode(data: Data(source.utf8))
        #expect(decoded.errorMessage == nil)
        let custom = SymbolMatcher(entries: CustomSymbolStore.mergedCatalog(customEntries: decoded.entries))
        for text in ["DESC", "desc", "order by price desc"] {
            #expect(custom.match(text: text)?.hits.first?.displayName == "自定义降序")
        }
        #expect(custom.match(text: "DESCRIPTION") == nil)
    }
}

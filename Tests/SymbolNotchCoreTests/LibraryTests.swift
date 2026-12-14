import Foundation
import SymbolNotchCore
import Testing

@Suite("设置与词库") struct LibraryTests {
    @Test func importConflicts() {
        let rows = SymbolImport.parse("符号\t名称\t含义\n∪\t并\t合并\n⊕\t异或\t不同为真\n⊕\t重复\t不能插入\n∑\t别名\t另一个求和\n∞\t缺少释义\t")
        let first = ImportPlan(rows: rows, catalog: SymbolCatalog.builtIn, overwrite: false)
        #expect(first.changes.map(\.symbol) == ["⊕"])
        #expect(first.items.filter { $0.issue != nil }.count == 3)
        let second = ImportPlan(rows: rows, catalog: SymbolCatalog.builtIn, overwrite: true)
        #expect(second.changes.map(\.symbol) == ["∪", "⊕"])
        #expect(
            CustomSymbolStore.mergedCatalog(customEntries: second.changes).first { $0.symbol == "∪" }?.name == "并")
    }
    @Test func roundTrip() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("test.json")
        let rows = SymbolImport.parse(
            ##"[{"symbol":"⊕","aliases":["xor"],"name":"异或","plainMeaning":"两者只有一个成立","codeExample":"x ^ y","diagram":"logicalOr","accentHex":"#55bb77"}]"##
        )
        let entry = try #require(rows.first?.entry)
        try CustomSymbolStore.save([entry], replacing: [], at: url)
        let loaded = CustomSymbolStore.load(from: url).entries
        #expect(loaded.first?.diagram == .logicalOr)
        #expect(loaded.first?.accentHex == "#55bb77")
        #expect(SymbolMatcher(entries: loaded).match(text: "xor")?.hits.first?.entry.symbol == "⊕")
        #expect(SymbolMatcher(entries: loaded).match(text: "A ⊕ B")?.hits.first?.entry.name == "异或")
        let backup = try CustomSymbolStore.encode(loaded)
        #expect(
            SymbolImport.parse(String(decoding: backup, as: UTF8.self)).first?.entry?.matchTokens == ["⊕", "xor"])
        #expect(throws: LibraryIssue.self) { try CustomSymbolStore.save([], replacing: [], at: url) }
        try CustomSymbolStore.save([], replacing: loaded, at: url)
        #expect(CustomSymbolStore.load(from: url.appendingPathExtension("bak")).entries == loaded)
        #expect(CustomSymbolStore.load(from: url).entries.isEmpty)
        try Data("broken".utf8).write(to: url)
        #expect(throws: LibraryIssue.self) { try CustomSymbolStore.save([entry], replacing: [], at: url) }
        #expect(try String(contentsOf: url, encoding: .utf8) == "broken")
    }
    @Test func templateDoesNotChangeTrigger() throws {
        let row = try #require(
            SymbolImport.parse(#"[{"symbol":"◆","name":"区间","plainMeaning":"测试","diagram":"closedInterval"}]"#)
                .first?.entry)
        #expect(SymbolMatcher(entries: [row]).match(text: "x ◆ y")?.hits.first?.entry.symbol == "◆")
        #expect(SymbolMatcher().match(text: "(a, b]")?.hits.first?.intervalMeta?.rightClosed == true)
    }
}

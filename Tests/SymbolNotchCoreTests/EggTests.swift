import Foundation
import Testing

@testable import SymbolNotchCore

@Suite("彩蛋隔离与导入") struct EggTests {
  let pixel = Data(
    base64Encoded:
      "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII="
  )!
  var example: Egg { Egg(keywords: ["DeepSeek", "大肥鱼"], images: [pixel]) }
  @Test func trigger() {
    let p = EggPack([example])
    #expect(p.match("DeepSeek", enabled: false) == nil)
    #expect(p.match(" deepSEEK \n", enabled: true) == p.items.first)
    #expect(p.match("大肥鱼", enabled: true) != nil)
    for input in ["关于 DeepSeek", "deeP", "https://deepseek.com", "DeepSeek\n下一行", "∪", ""] {
      #expect(p.match(input, enabled: true) == nil)
    }
    #expect(SymbolMatcher().match(text: "∪")?.hits.first?.entry.id == "union")
  }
  @Test func randomAndSingle() {
    var e = example
    #expect(e.pick(except: 0) == 0)
    e.images.append(pixel)
    #expect(e.pick(except: 0) == 1)
    #expect(e.pick(except: 1) == 0)
  }
  @Test func conflictAndValidation() throws {
    let p = EggPack([example])
    let other = Egg(keywords: ["new", "deepseek"], images: [pixel])
    #expect(p.adding(EggPack([other])) == p)
    #expect(throws: LibraryIssue.self) { try EggPack([example, other]).validate() }
    #expect(throws: LibraryIssue.self) {
      try EggPack([Egg(keywords: ["   "], images: [pixel])]).validate()
    }
    #expect(throws: LibraryIssue.self) {
      try EggPack([Egg(keywords: ["test"], images: [Data("not an image".utf8)])]).validate()
    }
    #expect(throws: LibraryIssue.self) {
      try EggPack([Egg(keywords: ["test"], seconds: 999, images: [pixel])]).validate()
    }
  }
  @Test func roundTrip() throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: url) }
    let p = EggPack([example])
    try p.save(url)
    #expect(try EggPack.load(url) == p)
    #expect(throws: LibraryIssue.self) { try EggPack([Egg()]).save(url) }
    #expect(try EggPack.load(url) == p)
    #expect(throws: LibraryIssue.self) { try EggPack.read(url, limit: 10) }
  }
}

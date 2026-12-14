import Testing

@testable import SymbolNotchCore

@Suite("彩蛋关键词索引") struct EggIndexTests {
  @Test func normalizationAndExactMatch() {
    let egg = Egg(keywords: ["  DeepSeek\t", "大肥鱼"])
    let index = EggIndex([Egg(keywords: ["", " \n"]), egg])
    for mode in EggMatchMode.allCases {
      #expect(index.matches("\n DEEPseek  ", mode: mode, ignoreURLs: true) == [egg])
      #expect(index.matches(" 大肥鱼 ", mode: mode, ignoreURLs: true) == [egg])
      #expect(index.matches(" \t\n", mode: mode, ignoreURLs: false).isEmpty)
      #expect(index.matches("无关文本", mode: mode, ignoreURLs: false).isEmpty)
    }
    #expect(index.matches("关于 DeepSeek", mode: .exact, ignoreURLs: false).isEmpty)
    #expect(index.matches("DeepSeek\n大肥鱼", mode: .exact, ignoreURLs: true).isEmpty)
  }

  @Test func smartChecksBothASCIIWordEdges() {
    let agi = Egg(keywords: ["AGI"])
    let code = Egg(keywords: ["429"])
    let index = EggIndex([code, agi])
    for text in ["magic", "xAGI", "AGI2", "_agi", "14290", "4290", "a429", "429_b"] {
      #expect(index.matches(text, mode: .smart, ignoreURLs: false).isEmpty)
    }
    let mixed = "magic 14290，错误429码，研究aGi方向！"
    #expect(index.matches(mixed, mode: .smart, ignoreURLs: true) == [code, agi])
    #expect(index.matches(mixed, mode: .contains, ignoreURLs: true) == [agi, code])
  }

  @Test func smartHandlesLiteralPunctuationAndMixedKeywords() {
    let cpp = Egg(keywords: ["C++"])
    let mixed = Egg(keywords: ["学AI"])
    let fish = Egg(keywords: ["鱼🐟"])
    let index = EggIndex([fish, mixed, cpp])
    #expect(index.matches("用c++学AI和养鱼🐟", mode: .smart, ignoreURLs: true) == [cpp, mixed, fish])
    #expect(index.matches("xc++ 学AI2", mode: .smart, ignoreURLs: false).isEmpty)
  }

  @Test func positionBeforeLengthAndDeduplicationByID() {
    let short = Egg(keywords: ["鱼"])
    let medium = Egg(keywords: ["鱼塘"])
    let long = Egg(keywords: ["小池", "鱼塘边", "鱼塘边"])
    let overlapping = Egg(keywords: ["塘边"])
    var duplicate = long
    duplicate.keywords = ["另一个名字"]
    let index = EggIndex([short, medium, overlapping, long, duplicate])
    for mode in [EggMatchMode.smart, .contains] {
      let hits = index.matches("鱼塘边的鱼，小池，另一个名字", mode: mode, ignoreURLs: false)
      #expect(hits == [long, medium, short, overlapping])
      let earlier = index.matches("鱼，鱼塘边", mode: mode, ignoreURLs: true)
      #expect(earlier == [short, long, medium, overlapping])
    }
  }

  @Test func identicalKeywordsKeepDistinctIDsInInputOrder() {
    let a = Egg(keywords: ["AGI", "agi"])
    let b = Egg(keywords: ["agi"])
    for mode in EggMatchMode.allCases {
      #expect(EggIndex([a, b, a]).matches("AGI", mode: mode, ignoreURLs: false) == [a, b])
    }
  }

  @Test func ignoreOnlyLinkRanges() {
    let agi = Egg(keywords: ["AGI"])
    let code = Egg(keywords: ["429"])
    let index = EggIndex([agi, code])
    let urls = ["HTTPS://example.com/AGI?code=429", "www.example.org/AGI/429", "file:///tmp/AGI/429"]
    for url in urls {
      for mode in [EggMatchMode.smart, .contains] {
        #expect(index.matches(url, mode: mode, ignoreURLs: true).isEmpty)
        #expect(index.matches(url, mode: mode, ignoreURLs: false) == [agi, code])
        let text = "🌏 \(url) 错误429，\(url) 关于AGI"
        #expect(index.matches(text, mode: mode, ignoreURLs: true) == [code, agi])
      }
    }
    let link = Egg(keywords: ["https://example.com/AGI"])
    let exact = EggIndex([link, agi])
    #expect(exact.matches(link.keywords[0], mode: .exact, ignoreURLs: true).isEmpty)
    #expect(exact.matches(link.keywords[0], mode: .exact, ignoreURLs: false) == [link])
    #expect(exact.matches("AGI https://example.com", mode: .exact, ignoreURLs: true).isEmpty)
  }

  @Test func noLegacyByteLimitOrResultCap() {
    let eggs = (0..<100).map { Egg(keywords: ["k\($0)"]) }
    let words = eggs.map { $0.keywords[0] }.joined(separator: " ")
    let text = String(repeating: "空", count: 100) + words
    #expect(EggIndex(eggs).matches(text, mode: .smart, ignoreURLs: false) == eggs)
  }
}

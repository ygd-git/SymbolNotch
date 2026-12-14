import Foundation
import Testing

@testable import SymbolNotchCore

@Suite("彩蛋保护与轮播") struct EggPolicyTests {
    @Test func defaultOptions() throws {
        let settings = EggOptions()
        #expect(settings.mode == .smart && settings.ignoreURLs)
        #expect(settings.maxCharacters == 200 && settings.repeatSeconds == 10)
        #expect(settings.pageLimit == 5 && settings.interval == 3)
        #expect(
            settings.burstProtection && settings.burstWindow == 2 && settings.burstCount == 3
                && settings.quietSeconds == 5)
        var changed = settings
        changed.mode = .contains
        changed.maxCharacters = 500
        changed.interval = 6
        changed.repeatSeconds = 0
        let data = try JSONEncoder().encode(changed)
        let decoded = try JSONDecoder().decode(EggOptions.self, from: data)
        #expect(decoded.checked == changed)
        changed.burstCount = -1
        changed.pageLimit = 20
        changed.interval = 0
        #expect(changed.checked.burstCount == 2 && changed.checked.pageLimit == 8 && changed.checked.interval == 2)
    }
    @Test func frequency() {
        var guardrail = EggPolicy()
        var options = EggOptions()
        let item = Egg(keywords: ["OpenAI"])
        let index = EggIndex([item])
        func allowed(_ time: Double) -> Bool {
            guardrail.noteCopy(at: time, options: options)
            return !guardrail.candidates("OpenAI", at: time, options: options, in: index).isEmpty
        }
        #expect(allowed(1))
        #expect(allowed(1.9))
        #expect(!allowed(2.9))
        #expect(guardrail.quiet(at: 7.89))
        #expect(!guardrail.quiet(at: 7.9))
        #expect(allowed(8))
        #expect(allowed(9))
        #expect(allowed(10))
        options.burstProtection = false
        for _ in 0..<15 { #expect(allowed(11)) }
    }
    @Test func lengthAndSelection() {
        var options = EggOptions()
        let i = EggIndex([Egg(keywords: ["甲"])])
        let policy = EggPolicy()
        let input = String(repeating: "甲", count: 200)
        #expect(policy.candidates(input, at: 0, options: options, in: i).count == 1)
        #expect(policy.candidates(input + "中", at: 0, options: options, in: i).isEmpty)
        #expect(TriggerPolicy.selectedText(input, secure: false) == nil)
        #expect(TriggerPolicy.selectedText(input, secure: false, limit: 200) == input)
        #expect(TriggerPolicy.selectedText(input, secure: true, limit: 200) == nil)
        #expect(TriggerPolicy.selectedText("甲\n乙", secure: false, limit: 200, allowLines: true) != nil)
        #expect(!TriggerPolicy.fits("a" + String(repeating: "\u{301}", count: 5000), limit: 500))
        options.maxCharacters = 500
        #expect(policy.candidates(input + input, at: 0, options: options, in: i).count == 1)
        #expect(policy.candidates(String(repeating: input, count: 5000), at: 0, options: options, in: i).isEmpty)
    }
    @Test func perSlideCooldownBeforeLimit() {
        let items = ["甲", "乙", "丙"].map { Egg(keywords: [$0]) }
        let index = EggIndex(items)
        var policy = EggPolicy()
        var options = EggOptions()
        options.pageLimit = 2
        func ids(_ time: Double) -> [UUID] {
            policy.candidates("甲乙丙", at: time, options: options, in: index).map(\.id)
        }
        #expect(ids(1) == [items[0].id, items[1].id])
        policy.didDisplay(items[0].id, at: 1)
        #expect(ids(2) == [items[1].id, items[2].id])
        policy.didDisplay(items[1].id, at: 3)
        #expect(ids(10.9) == [items[2].id])
        #expect(ids(11) == [items[0].id, items[2].id])
        options.repeatSeconds = 0
        #expect(ids(11) == [items[0].id, items[1].id])
    }
    @Test func carouselPausesAndFadesOnce() {
        var c = CardTimeline()
        c.show(seconds: 3, replacing: false, pages: 3)
        c.tick(3.25, pointerInside: false)
        #expect(c.page == 1 && !c.leaving && c.opacity == 1 && c.fraction == 1)
        c.tick(50, pointerInside: true)
        #expect(c.page == 1 && !c.finished)
        c.select(0)
        c.tick(0.1, pointerInside: false)
        #expect(c.page == 0 && c.fraction == 1)
        c.select(99)
        #expect(c.page == 0)
        c.tick(3, pointerInside: false)
        c.tick(3, pointerInside: false)
        #expect(c.page == 2 && !c.leaving)
        c.tick(3.2, pointerInside: false)
        #expect(c.leaving && !c.finished)
        c.tick(0.3, pointerInside: false)
        #expect(c.finished)
    }
    @Test func cancelAndReplace() {
        var c = CardTimeline()
        c.show(seconds: 3, replacing: false, pages: 5)
        c.tick(1, pointerInside: false)
        c.close()
        c.select(2)
        c.tick(0.5, pointerInside: true)
        #expect(c.page == 0 && c.finished)
        c.show(seconds: 2, replacing: false, pages: 2)
        c.tick(2.25, pointerInside: false)
        #expect(c.page == 1)
        c.show(seconds: 5, replacing: true)
        c.tick(5.6, pointerInside: false)
        #expect(c.page == 0 && c.finished)
    }
}

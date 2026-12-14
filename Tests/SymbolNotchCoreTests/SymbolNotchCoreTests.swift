import CoreGraphics
import Foundation
import Testing
@testable import SymbolNotchCore

@Suite("SymbolNotchCore Tests")
struct SymbolNotchCoreTests {
    let matcher = SymbolMatcher()

    @Test("Exact single symbol matching with and without whitespace")
    func exactSingleSymbols() {
        let samples: [(String, String)] = [
            ("∪", "union"),
            ("  ∈  ", "belongs"),
            ("∉", "not-belongs"),
            ("⊂", "proper-subset"),
            ("⊆", "subset"),
            ("∩", "intersection"),
            ("∅", "empty-set"),
            ("∀", "for-all"),
            ("∃", "exists"),
            ("⇒", "implies"),
            ("→", "maps-to"),
            ("⇔", "iff"),
            ("≠", "not-equal"),
            ("≤", "less-or-equal"),
            ("≥", "greater-or-equal"),
            ("≈", "approx"),
            ("Σ", "sum"),
            ("∑", "sum"),
            ("[a, b]", "closed-interval"),
            ("(a, b)", "open-interval"),
            ("[a, b)", "half-open-interval")
        ]

        for (input, expectedId) in samples {
            let result = matcher.match(text: input)
            #expect(result != nil, "Expected match for \(input)")
            #expect(result?.isFormula == false)
            #expect(result?.hits.first?.entry.id == expectedId)
        }
    }

    @Test("Short formula extracts symbols in order")
    func shortFormulaExtraction() {
        let single = matcher.match(text: "startTime ∈ D2")
        #expect(single?.isFormula == true)
        #expect(single?.hits.map(\.entry.id) == ["belongs"])

        let multi = matcher.match(text: "∀ x ∈ list, x > 0")
        #expect(multi?.isFormula == true)
        #expect(multi?.hits.map(\.entry.id) == ["for-all", "belongs"])

        let intersectEmpty = matcher.match(text: "A ∩ B = ∅")
        #expect(intersectEmpty?.isFormula == true)
        #expect(intersectEmpty?.hits.map(\.entry.id) == ["intersection", "empty-set"])

        let iff = matcher.match(text: "有效 ⇔ SUM(数量) > 0")
        #expect(iff?.isFormula == true)
        #expect(iff?.hits.map(\.entry.id) == ["iff"])
    }

    @Test("Dynamic interval parsing extracts concrete endpoints and closed/open flags")
    func dynamicIntervals() {
        let halfOpen = matcher.match(text: "[00:00, 24:00)")
        #expect(halfOpen != nil)
        #expect(halfOpen?.isFormula == false)
        let meta = halfOpen?.hits.first?.intervalMeta
        #expect(meta?.leftValue == "00:00")
        #expect(meta?.rightValue == "24:00")
        #expect(meta?.leftClosed == true)
        #expect(meta?.rightClosed == false)
        #expect(meta?.intervalTypeName == "左闭右开区间")

        let nested = matcher.match(text: "t ∈ [00:00, 24:00)")
        #expect(nested?.isFormula == true)
        #expect(nested?.hits.count == 2)
        #expect(nested?.hits[0].entry.id == "belongs")
        #expect(nested?.hits[1].intervalMeta?.leftValue == "00:00")
        #expect(nested?.hits[1].intervalMeta?.rightClosed == false)
    }

    @Test("Guardrails ignore normal text, code snippets, function calls, URLs, and long strings")
    func guardrailsIgnoreNoise() {
        #expect(matcher.match(text: "") == nil)
        #expect(matcher.match(text: "   ") == nil)
        #expect(matcher.match(text: "今天下午三点开会同步需求") == nil)
        #expect(matcher.match(text: "if (a >= b && c != d)") == nil)
        #expect(matcher.match(text: "compute(1, 2)") == nil)
        #expect(matcher.match(text: "https://example.com/a∈b") == nil)
        #expect(matcher.match(text: "第一行\nA ∪ B") == nil)
        #expect(matcher.match(text: "这是一段非常非常长的业务需求描述文字，虽然里面出现了 ∪ 符号但绝不应该误弹出来打扰用户阅读体验") == nil)

        // When short formula mode is disabled, formulas should not trigger while single symbols still do
        #expect(matcher.match(text: "startTime ∈ D2", allowShortFormula: false) == nil)
        #expect(matcher.match(text: "∪", allowShortFormula: false) != nil)
    }

    @Test("Notch layout aligns with physical notch when available and top-centers on external display")
    func notchLayoutCalculation() {
        // 1. MacBook Pro with physical notch
        let notchedScreen = ScreenMetrics(
            frame: CGRect(x: 0, y: 0, width: 1512, height: 982),
            visibleFrame: CGRect(x: 0, y: 0, width: 1512, height: 945),
            safeAreaTop: 37,
            auxiliaryTopLeft: CGRect(x: 0, y: 945, width: 650, height: 37),
            auxiliaryTopRight: CGRect(x: 862, y: 945, width: 650, height: 37)
        )
        let notchedPlacement = NotchLayout.computePlacement(
            screen: notchedScreen,
            contentWidth: 460,
            contentHeight: 156,
            wingPadding: 18
        )
        #expect(notchedPlacement.attachedToPhysicalNotch == true)
        #expect(notchedPlacement.topContentInset == 37)
        #expect(notchedPlacement.windowFrame.maxY == 982)
        #expect(abs(notchedPlacement.windowFrame.midX - 756) <= 1)

        // 2. External display without notch (like Redmi 27 NF)
        let externalScreen = ScreenMetrics(
            frame: CGRect(x: 0, y: 0, width: 1920, height: 1080),
            visibleFrame: CGRect(x: 0, y: 0, width: 1920, height: 1055),
            safeAreaTop: 0,
            auxiliaryTopLeft: nil,
            auxiliaryTopRight: nil
        )
        let externalPlacement = NotchLayout.computePlacement(
            screen: externalScreen,
            contentWidth: 460,
            contentHeight: 156,
            wingPadding: 18
        )
        #expect(externalPlacement.attachedToPhysicalNotch == false)
        #expect(externalPlacement.topContentInset == 10)
        #expect(externalPlacement.windowFrame.maxY == 1080)
        #expect(abs(externalPlacement.windowFrame.midX - 960) <= 1)
    }

    @Test("Custom JSON symbol store decodes and merges cleanly")
    func customSymbolDecoding() {
        let data = Data(CustomSymbolStore.sampleTemplateJSON.utf8)
        let loaded = CustomSymbolStore.decode(data: data)
        #expect(loaded.errorMessage == nil)
        #expect(loaded.entries.count == 2)
        #expect(loaded.entries[0].symbol == "∧")

        let merged = CustomSymbolStore.mergedCatalog(customEntries: loaded.entries)
        let customMatcher = SymbolMatcher(entries: merged)
        let hit = customMatcher.match(text: "已实名 ∧ 未冻结")
        #expect(hit?.hits.first?.entry.symbol == "∧")
        #expect(hit?.hits.first?.entry.isCustom == true)
    }
}

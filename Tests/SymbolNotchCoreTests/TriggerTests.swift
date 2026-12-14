import Testing

@testable import SymbolNotchCore

@Suite("Selection and fade") struct TriggerTests {
    @Test func privacyAndNormalization() {
        #expect(TriggerPolicy.selectedText(" ∪\n", secure: false) == "∪")
        #expect(TriggerPolicy.selectedText(" ∪\n", secure: true) == nil)
        #expect(TriggerPolicy.selectedText(" \n ", secure: false) == nil)
        #expect(TriggerPolicy.selectedText("∪\n∩", secure: false) == nil)
        #expect(TriggerPolicy.selectedText(String(repeating: "x", count: 41), secure: false) == nil)
        #expect(TriggerPolicy.selectedText("startTime ∈ D2", secure: false) == "startTime ∈ D2")
    }
    @Test func skipDoubleTrigger() {
        var gate = TriggerPolicy()
        func accepts(_ value: String, source: TriggerSource, at time: Double, cardVisible: Bool) -> Bool {
            gate.accepts(value, source: source, at: time, cardVisible: cardVisible)
        }
        #expect(accepts("∪", source: .selection, at: 1, cardVisible: false) == true)
        #expect(accepts("∪", source: .selection, at: 1.1, cardVisible: true) == false)
        #expect(accepts("  ∪", source: .copy, at: 3.5, cardVisible: true) == false)
        #expect(accepts("∪", source: .copy, at: 3.6, cardVisible: true) == true)
        #expect(accepts("∪", source: .selection, at: 4.6, cardVisible: true) == false)
        #expect(accepts("∩", source: .selection, at: 4.7, cardVisible: true) == true)
        #expect(accepts("∩", source: .copy, at: 11, cardVisible: false) == true)
    }
    @Test func autoFade() {
        var c = CardTimeline()
        c.show(seconds: 3, replacing: false)
        c.tick(0.125, pointerInside: false)
        #expect(c.opacity == 0.5)
        c.tick(0.125, pointerInside: false)
        #expect(c.opacity == 1 && c.fraction == 1)
        c.tick(3, pointerInside: false)
        #expect(c.leaving && !c.finished)
        c.tick(0.225, pointerInside: false)
        #expect(c.opacity == 0.5)
        c.tick(0.225, pointerInside: false)
        #expect(c.finished)
    }
    @Test func rescueDuringExit() {
        var c = CardTimeline()
        c.show(seconds: 5, replacing: false)
        c.tick(5.5, pointerInside: false)
        #expect(c.leaving)
        c.tick(0.25, pointerInside: true)
        #expect(c.hovered && c.opacity == 1 && !c.finished)
        c.tick(15, pointerInside: true)
        #expect(!c.leaving)
        c.tick(0.05, pointerInside: false)
        #expect(c.fraction >= 0.2)
        c.tick(0.95, pointerInside: false)
        #expect(!c.leaving)
        c.tick(0.6, pointerInside: false)
        #expect(c.finished)
    }
    @Test func replaceAndClose() {
        var c = CardTimeline()
        c.show(seconds: 5, replacing: false)
        c.tick(1, pointerInside: true)
        c.show(seconds: 3, replacing: true)
        #expect(c.opacity == 1 && c.fraction == 1)
        c.tick(4, pointerInside: false, hold: true)
        #expect(c.fraction == 1)
        c.close()
        c.tick(0.5, pointerInside: true)
        #expect(c.finished)
    }
}

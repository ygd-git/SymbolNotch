import Foundation

/// A single clock for both types of cards. Manual closes cannot be reversed by hover.
public struct CardTimeline {
    public static let entry = 0.25, exit = 0.45, swap = 0.18
    public private(set) var opacity = 0.0
    public private(set) var fraction = 0.0
    public private(set) var hovered = false
    public private(set) var finished = true
    public private(set) var leaving = false
    private var remaining = 0.0, duration = 1.0
    public private(set) var page = 0
    private var pageCount = 1
    private var manual = false
    public init() {}
    public mutating func show(seconds: Double, replacing: Bool, pages: Int = 1) {
        page = 0
        pageCount = max(1, pages)
        if !replacing { opacity = 0 }
        duration = max(1, seconds)
        remaining = duration
        fraction = 1
        finished = false
        manual = false
        leaving = false
        hovered = false
    }
    public mutating func select(_ index: Int) {
        guard !manual, !finished, (0..<pageCount).contains(index) else { return }
        page = index
        remaining = duration
        fraction = 1
        leaving = false
    }
    public mutating func close() {
        manual = true
        leaving = true
        hovered = false
    }
    public mutating func tick(_ elapsed: Double, pointerInside: Bool, hold: Bool = false) {
        guard !finished else { return }
        var dt = max(0, elapsed)
        let pause = pointerInside && !manual
        if pause { leaving = false }
        if hovered && !pause && !manual {
            remaining = max(remaining, 1)
            dt = 0
        }
        hovered = pause
        if !leaving && opacity < 1 {
            let used = min(dt, (1 - opacity) * Self.entry)
            opacity = min(1, opacity + used / Self.entry)
            dt -= used
        }
        if !leaving && !pause && !hold {
            let spent = min(dt, remaining)
            remaining -= spent
            dt -= spent
            if remaining <= 0 {
                // Never walk through several pictures in a single tick after a system stall.
                if page + 1 < pageCount { select(page + 1) } else { leaving = true }
            }
        }
        fraction = remaining / duration
        if leaving {
            opacity = max(0, opacity - dt / Self.exit)
            if opacity <= 0.000001 {
                finished = true
                opacity = 0
            }
        }
    }
}

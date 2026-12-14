import Foundation

public struct EggOptions: Codable, Equatable, Sendable {
    public var mode: EggMatchMode = .smart
    public var maxCharacters = 200
    public var ignoreURLs = true
    public var burstProtection = true
    public var burstCount = 3
    public var burstWindow = 2
    public var quietSeconds = 5
    public var repeatSeconds = 10
    public var pageLimit = 5
    public var interval = 3
    public init() {}

    public var checked: Self {
        var s = self
        s.maxCharacters = min(500, max(40, maxCharacters))
        s.burstCount = min(10, max(2, burstCount))
        s.burstWindow = min(10, max(1, burstWindow))
        s.quietSeconds = min(60, max(1, quietSeconds))
        s.repeatSeconds = min(120, max(0, repeatSeconds))
        s.pageLimit = min(8, max(1, pageLimit))
        s.interval = min(10, max(2, interval))
        return s
    }
}

/// Monotonic timestamps and rule IDs only. Never retains a copied or selected string.
public struct EggPolicy {
    private var copies: [TimeInterval] = []
    private var until = -Double.infinity
    private var displayed: [UUID: TimeInterval] = [:]
    public init() {}

    /// Called on observed clipboard changes, before asking for text (including oversized copies).
    @discardableResult
    public mutating func noteCopy(at now: TimeInterval, options: EggOptions) -> Bool {
        guard options.burstProtection else { return false }
        copies.removeAll { now - $0 >= Double(options.burstWindow) }
        copies.append(now)
        if copies.count >= options.burstCount {
            copies.removeFirst()
            until = now + Double(options.quietSeconds)
        }
        return now < until
    }
    public func quiet(at now: TimeInterval) -> Bool { now < until }
    public mutating func didDisplay(_ id: UUID, at now: TimeInterval) { displayed[id] = now }
    public func candidates(_ text: String, at now: TimeInterval, options: EggOptions, in index: EggIndex) -> [Egg]
    {
        guard !quiet(at: now), TriggerPolicy.fits(text, limit: options.maxCharacters) else { return [] }
        let hits = index.matches(text, mode: options.mode, ignoreURLs: options.ignoreURLs)
        return Array(
            hits.lazy.filter { egg in
                guard let last = displayed[egg.id] else { return true }
                return now - last >= Double(options.repeatSeconds)
            }.prefix(options.pageLimit))
    }
}

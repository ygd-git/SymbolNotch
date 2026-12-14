import Foundation

public enum TriggerSource: Sendable { case copy, selection }

/// Keep only a process-local fingerprint of the last *matched* card, never a clipboard history.
public struct TriggerPolicy {
    private var last: (fingerprint: Int, source: TriggerSource, time: TimeInterval)?
    public init() {}
    public mutating func accepts(_ value: String, source: TriggerSource, at time: TimeInterval, cardVisible: Bool)
        -> Bool
    {
        let key = value.trimmingCharacters(in: .whitespacesAndNewlines).hashValue
        if let last, last.fingerprint == key {
            let elapsed = time - last.time
            if source == .selection && elapsed < 1.5 { return false }
            if source == .copy && last.source == .selection && (cardVisible || elapsed < 1.5) {
                // Consume the pair. A second explicit copy should still trigger normally.
                self.last = (key, .copy, time)
                return false
            }
        }
        last = (key, source, time)
        return true
    }

    public static let maxInputBytes = 8192
    public static func fits(_ raw: String, limit: Int) -> Bool {
        guard (1...500).contains(limit), !raw.isEmpty,
            raw.utf8.prefix(maxInputBytes + 1).count <= maxInputBytes
        else { return false }
        return raw.prefix(limit + 1).count <= limit
    }
    public static func selectedText(_ raw: String, secure: Bool, limit: Int = 40, allowLines: Bool = false)
        -> String?
    {
        guard !secure, fits(raw, limit: limit) else { return nil }
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, allowLines || text.rangeOfCharacter(from: .newlines) == nil else { return nil }
        return text
    }
}

import Foundation

public enum EggMatchMode: String, Codable, CaseIterable, Sendable {
  case smart, exact, contains
}

/// Immutable keyword trie. Terminals reference the original items, not copies of their images.
public struct EggIndex: Sendable {
  private struct Node: Sendable {
    var children: [Character: Int] = [:]
    var itemIndices: [Int] = []
  }

  private let items: [Egg]
  private let nodes: [Node]
  private static let linkDetector = try? NSDataDetector(
    types: NSTextCheckingResult.CheckingType.link.rawValue)

  public init(_ items: [Egg]) {
    self.items = items
    var nodes = [Node()]
    for (index, item) in items.enumerated() {
      for word in item.keywords {
        let key = Egg.key(word)
        guard !key.isEmpty else { continue }
        var node = 0
        for character in key {
          if let child = nodes[node].children[character] {
            node = child
          } else {
            let child = nodes.count
            nodes[node].children[character] = child
            nodes.append(Node())
            node = child
          }
        }
        nodes[node].itemIndices.append(index)
      }
    }
    self.nodes = nodes
  }

  public func matches(_ text: String, mode: EggMatchMode, ignoreURLs: Bool) -> [Egg] {
    guard nodes.count > 1 else { return [] }
    let key = Egg.key(text)
    guard !key.isEmpty else { return [] }
    let segments = ignoreURLs ? Self.nonLinkSegments(key) : [key[...]]
    // Even a single excluded link prevents a whole-text match.
    if mode == .exact && segments.count != 1 { return [] }

    var seen = Set<UUID>()
    var result: [Egg] = []
    var terminals: [Int] = []
    for segment in segments {
      let characters = Array(segment)
      for start in characters.indices {
        if mode == .exact && start != 0 { break }
        if mode == .smart && Self.insideWord(characters, at: start) { continue }
        terminals.removeAll(keepingCapacity: true)
        var node = 0
        for end in start..<characters.count {
          guard let child = nodes[node].children[characters[end]] else { break }
          node = child
          if nodes[node].itemIndices.isEmpty { continue }
          if mode == .exact && end + 1 != characters.count { continue }
          if mode == .smart && Self.insideWord(characters, at: end + 1) { continue }
          terminals.append(node)
        }
        // Starts are already in reading order; visit the longest prefix first at each start.
        for terminal in terminals.reversed() {
          for index in nodes[terminal].itemIndices where seen.insert(items[index].id).inserted {
            result.append(items[index])
          }
        }
      }
    }
    return result
  }

  // Only ASCII word characters join: Chinese immediately next to an English word is a boundary.
  private static func insideWord(_ characters: [Character], at offset: Int) -> Bool {
    func isWord(_ c: Character) -> Bool {
      c.isASCII && (c.isLetter || c.isNumber || c == "_")
    }
    return offset > 0 && offset < characters.count
      && isWord(characters[offset - 1]) && isWord(characters[offset])
  }

  // Keep the text on either side separate so a keyword cannot span an excluded link.
  private static func nonLinkSegments(_ key: String) -> [Substring] {
    guard key.contains(".") || key.contains(":") else { return [key[...]] }
    guard let linkDetector else { return [] }
    var segments: [Substring] = []
    var start = key.startIndex
    for link in linkDetector.matches(in: key, range: NSRange(key.startIndex..., in: key)) {
      guard let range = Range(link.range, in: key) else { return [] }
      segments.append(key[start..<range.lowerBound])
      start = range.upperBound
    }
    segments.append(key[start...])
    return segments
  }
}

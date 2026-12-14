import Foundation
import ImageIO
import UniformTypeIdentifiers

public struct Egg: Identifiable, Equatable, Codable, Sendable {
  public var id: UUID
  public var keywords: [String]
  public var caption: String
  public var color: String
  public var seconds: Int
  public var images: [Data]

  public init(
    keywords: [String] = [], caption: String = "", color: String = "#65D5FA", seconds: Int = 5,
    images: [Data] = []
  ) {
    self.id = UUID()
    self.keywords = keywords
    self.caption = caption
    self.color = color
    self.seconds = seconds
    self.images = images
  }
  public static func key(_ s: String) -> String {
    s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
  }
  public func pick(except last: Int?) -> Int? {
    if images.count == 1 { return 0 }
    return images.indices.filter { $0 != last }.randomElement()
  }
}

public struct EggPack: Codable, Sendable, Equatable {
  public var items: [Egg]
  private let version: Int
  public init(_ items: [Egg] = []) {
    version = 1
    self.items = items
  }
  public static let limit = 48 * 1024 * 1024
  public static let imageLimit = 8 * 1024 * 1024
  public func match(_ text: String, enabled: Bool) -> Egg? {
    guard enabled, text.utf8.prefix(513).count <= 512 else { return nil }
    let key = Egg.key(text)
    return items.first { $0.keywords.contains { Egg.key($0) == key } }
  }
  public static func checkImage(_ data: Data) throws {
    guard !data.isEmpty, data.count <= imageLimit,
      let src = CGImageSourceCreateWithData(
        data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
      let type = CGImageSourceGetType(src) as String?,
      [UTType.png.identifier, UTType.jpeg.identifier, UTType.gif.identifier].contains(type),
      (1...200).contains(CGImageSourceGetCount(src)), CGImageSourceGetStatus(src) == .statusComplete
    else {
      throw LibraryIssue("图片无效。请用 8 MB 以内的 PNG、JPEG 或 GIF（最多 200 帧）。")
    }
    var pixels = 0
    for i in 0..<CGImageSourceGetCount(src) {
      guard let props = CGImageSourceCopyPropertiesAtIndex(src, i, nil) as? [CFString: Any],
        let w = props[kCGImagePropertyPixelWidth] as? Int,
        let h = props[kCGImagePropertyPixelHeight] as? Int,
        (1...8192).contains(w), (1...8192).contains(h), w * h <= 24_000_000
      else { throw LibraryIssue("图片超过 2400 万像素或尺寸无效。") }
      pixels += w * h
      guard pixels <= 40_000_000 else { throw LibraryIssue("动图过大，请减少帧数或缩小分辨率。") }
    }
    guard
      CGImageSourceCreateThumbnailAtIndex(
        src, 0,
        [
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceThumbnailMaxPixelSize: 128,
        ] as CFDictionary) != nil
    else { throw LibraryIssue("图片无法解码。") }
  }
  public func validate() throws {
    guard version == 1, items.count <= 100, Set(items.map(\.id)).count == items.count else {
      throw LibraryIssue("不支持此版本、条目 ID 重复或超过 100 条。")
    }
    var seen = Set<String>()
    var total = 0
    for e in items {
      guard (1...10).contains(e.keywords.count), (1...12).contains(e.images.count),
        e.caption.count <= 80, (2...15).contains(e.seconds),
        e.color.range(of: "^#[0-9a-fA-F]{6}$", options: .regularExpression) != nil
      else { throw LibraryIssue("每条需 1–10 个关键词、1–12 张图、最多 80 字文案、2–15 秒和有效的主题色。") }
      for word in e.keywords {
        let k = Egg.key(word)
        guard !k.isEmpty, word.count <= 40, word.rangeOfCharacter(from: .controlCharacters) == nil,
          !word.contains("，"), !word.contains(",")
        else { throw LibraryIssue("关键词须为 1–40 字的单行文本，不含逗号。") }
        guard seen.insert(k).inserted else { throw LibraryIssue("关键词「\(word)」重复，请改用其他名称。") }
      }
      for image in e.images {
        total += image.count
        guard total <= 35 * 1024 * 1024 else { throw LibraryIssue("图片总大小不能超过 35 MB。") }
        try Self.checkImage(image)
      }
    }
  }
  public static func read(_ url: URL, limit: Int) throws -> Data {
    let file = try FileHandle(forReadingFrom: url)
    defer { try? file.close() }
    guard let d = try file.read(upToCount: limit + 1), !d.isEmpty, d.count <= limit else {
      throw LibraryIssue("文件为空或超过 \(limit / 1_048_576) MB。")
    }
    return d
  }
  public static func load(_ url: URL) throws -> EggPack {
    let data = try read(url, limit: limit)
    guard let pack = try? JSONDecoder().decode(Self.self, from: data) else {
      throw LibraryIssue("请使用 SymbolNotch 导出的彩蛋包 JSON，不能使用符号库备份。")
    }
    try pack.validate()
    return pack
  }
  public func save(_ url: URL) throws {
    try validate()
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.withoutEscapingSlashes]
    let data = try encoder.encode(self)
    guard data.count <= Self.limit else { throw LibraryIssue("彩蛋包超过 48 MB，请减少图片。") }
    try data.write(to: url, options: .atomic)
  }
  public func adding(_ other: Self) -> Self {
    var result = self
    var used = Set(items.flatMap(\.keywords).map(Egg.key))
    for var item in other.items where item.keywords.allSatisfy({ !used.contains(Egg.key($0)) }) {
      if result.items.contains(where: { $0.id == item.id }) { item.id = UUID() }
      result.items.append(item)
      used.formUnion(item.keywords.map(Egg.key))
    }
    return result
  }
}

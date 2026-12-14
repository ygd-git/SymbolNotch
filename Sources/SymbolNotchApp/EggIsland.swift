import AppKit
import SwiftUI
import SymbolNotchCore

struct EggPresentation: Identifiable {
  let id = UUID()
  let item: Egg
  let index: Int
}

// AppKit handles GIF timing and image orientation. Keep the original aspect ratio.
struct EggPicture: NSViewRepresentable {
  let data: Data
  var animate = false
  final class Picture: NSImageView {
    var source: Data?
    override var intrinsicContentSize: NSSize { NSSize(width: -1, height: -1) }
  }
  func makeNSView(context: Context) -> Picture {
    let v = Picture()
    v.imageScaling = .scaleProportionallyUpOrDown
    v.imageAlignment = .alignCenter
    v.isEditable = false
    return v
  }
  func updateNSView(_ v: Picture, context: Context) {
    if v.source != data {
      v.source = data
      v.image = NSImage(data: data)
    }
    v.animates = animate && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
  }
  static func dismantleNSView(_ v: Picture, coordinator: ()) {
    v.animates = false
    v.image = nil
  }
}

struct EggIsland: View {
  let egg: EggPresentation
  @ObservedObject var model: NotchViewModel
  let close: () -> Void
  let select: (Int) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduced
  private var many: Bool { model.slides.count > 1 }
  private var tone: Color { Color(hex: egg.item.color) }
  var body: some View {
    ZStack {
      page(egg).id(egg.id)
        .transition(
          reduced
            ? .opacity
            : .asymmetric(
              insertion: .move(edge: .trailing).combined(with: .opacity),
              removal: .move(edge: .leading).combined(with: .opacity)))
    }.frame(maxWidth: .infinity, maxHeight: .infinity)
      .clipped()
      .animation(.easeInOut(duration: reduced ? 0.14 : 0.32), value: egg.id)
      .overlay(alignment: .topTrailing) {
        Button(action: close) {
          Image(systemName: "xmark.circle.fill").font(.title3).foregroundStyle(.white.opacity(0.68))
        }.buttonStyle(.plain).help("收起彩蛋").padding(.top, 6)
      }
      .overlay(alignment: .bottomTrailing) {
        VStack(spacing: 4) {
          if many {
            HStack(spacing: 1) {
              ForEach(model.slides.indices, id: \.self) { i in
                Button {
                  select(i)
                } label: {
                  Capsule().fill(i == model.selectedIndex ? Color.white : .white.opacity(0.33))
                    .frame(width: i == model.selectedIndex ? 15 : 6, height: 6)
                    .frame(width: 21, height: 20).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel(
                  "第 \(i+1) 张：\(model.slides[i].item.keywords.first ?? "")")
              }
            }
          }
          GeometryReader { g in
            Capsule().fill(.white.opacity(0.15)).overlay(alignment: .leading) {
              Capsule().fill(tone).frame(width: g.size.width * model.progress)
            }
          }.frame(height: 3)
        }.padding(.leading, 204).padding(.bottom, 6)
      }
      .foregroundStyle(.white).padding(.horizontal, 30).padding(.top, model.topContentInset + 9)
      .padding(.bottom, 17)
      .background(
        NotchWingShape().fill(.black).overlay(
          NotchWingShape().fill(
            LinearGradient(
              colors: [tone.opacity(0.36), tone.opacity(0.05)],
              startPoint: .bottomLeading, endPoint: .topTrailing)))
      )
      .overlay(NotchWingShape().stroke(tone.opacity(0.45), lineWidth: 0.8))
  }
  private func page(_ slide: EggPresentation) -> some View {
    let e = slide.item
    return HStack(spacing: 18) {
      EggPicture(data: e.images[slide.index], animate: true)
        .frame(width: 186, height: 200)
        .background(.black.opacity(0.32)).clipShape(RoundedRectangle(cornerRadius: 16))
      VStack(alignment: .leading, spacing: 7) {
        HStack(spacing: 6) {
          Image(systemName: "sparkles").foregroundStyle(Color(hex: e.color))
          Text("隐藏彩蛋")
          if many {
            Text("·  \(model.selectedIndex + 1) / \(model.slides.count)").monospacedDigit()
            if model.isHovering { Image(systemName: "pause.fill") }
          }
        }.font(.caption.weight(.medium)).foregroundStyle(.white.opacity(0.68)).frame(height: 18)
        Spacer(minLength: 0)
        Text(e.keywords.first ?? "").font(
          .system(size: model.largeText ? 25 : 22, weight: .bold, design: .rounded)
        )
        .lineLimit(2).minimumScaleFactor(0.65)
        if !e.caption.isEmpty {
          Text(e.caption).font(.system(size: model.largeText ? 16 : 14)).foregroundStyle(
            .white.opacity(0.86)
          )
          .lineSpacing(2).lineLimit(4).minimumScaleFactor(0.8)
        }
        Spacer(minLength: 0)
      }.padding(.top, 6).padding(.bottom, many ? 36 : 15).frame(maxWidth: .infinity, alignment: .leading)
    }
  }
}

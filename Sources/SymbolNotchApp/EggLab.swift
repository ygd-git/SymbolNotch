import AppKit
import SwiftUI
import SymbolNotchCore
import UniformTypeIdentifiers

struct EggLab: View {
  @ObservedObject var controller: AppController
  @State private var showOptions = false
  @State private var editing: Egg?
  @State private var removal: Egg?
  @State private var incoming: EggPack?
  @State private var problem: String?
  @State private var notice = ""
  private var items: [Egg] { controller.eggs.items }
  private var additions: [Egg] {
    guard let incoming else { return [] }
    return Array(controller.eggs.adding(incoming).items.dropFirst(items.count))
  }
  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 10) {
        Text("彩蛋实验室").font(.title2.bold())
        Text("\(items.count) 项").foregroundStyle(.secondary)
        Spacer()
        Button {
          showOptions = true
        } label: {
          Label("触发保护", systemImage: "slider.horizontal.3")
        }
        Button {
          exportPack()
        } label: {
          Label("导出", systemImage: "square.and.arrow.up")
        }.disabled(items.isEmpty)
        Button {
          importPack()
        } label: {
          Label("导入彩蛋包", systemImage: "square.and.arrow.down")
        }
        Button {
          editing = Egg()
        } label: {
          Label("新增彩蛋", systemImage: "plus")
        }.buttonStyle(.borderedProminent).keyboardShortcut("n")
      }.disabled(controller.eggError != nil).padding(.horizontal, 20).frame(height: 64)
      Divider()
      HStack(spacing: 14) {
        Image(systemName: "sparkles").font(.title).foregroundStyle(.orange).frame(
          width: 46, height: 46
        ).background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 13))
        VStack(alignment: .leading, spacing: 5) {
          Text(controller.eggsEnabled ? "命中关键词，收获一点惊喜" : "正经的办公软件。至少默认是。 ").font(.headline)
          Text(!controller.isMonitoring ? "自动识别已暂停，仍可手动预览。" : "\(controller.eggOptions.mode.label) · 最多 \(controller.eggOptions.maxCharacters) 字 · 最多展示 \(controller.eggOptions.pageLimit) 张")
            .font(.callout).foregroundStyle(.secondary)
        }
        Spacer()
        Toggle("开启彩蛋", isOn: $controller.eggsEnabled).toggleStyle(.switch).fixedSize().disabled(
          items.isEmpty && !controller.eggsEnabled)
      }.padding(16).background(.orange.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
        .padding(20)
      if let error = controller.eggError {
        ContentUnavailableView(
          "读取失败，已保护原文件", systemImage: "exclamationmark.triangle", description: Text(error))
        Button("重试") { controller.loadEggs() }
      } else if items.isEmpty {
        ContentUnavailableView {
          Label("给一个词配一张图", systemImage: "photo.on.rectangle.angled")
        } description: {
          Text("比如选中或复制「下班」，让自家猫咪在刘海下接你。\n多张图片会随机出现，保存后可先预览再开启。")
        } actions: {
          Button("创建第一个彩蛋") { editing = Egg() }.buttonStyle(.borderedProminent)
        }
      } else {
        ScrollView {
          LazyVStack(spacing: 10) {
            ForEach(items) { e in row(e) }
          }.padding(.horizontal, 20).padding(.bottom, 16)
        }
      }
      Divider()
      HStack {
        Image(systemName: "lock.shield")
        Text(notice.isEmpty ? "图片仅存本机 · 会议前可从菜单栏一键关闭彩蛋" : notice).lineLimit(2)
        Spacer()
        if !items.isEmpty { Text("\(items.flatMap(\.keywords).count) 个关键词") }
      }.font(.caption).foregroundStyle(.secondary).padding(.horizontal, 20).frame(height: 40)
    }.frame(maxWidth: .infinity, maxHeight: .infinity).task {
        controller.loadEggs()
        if controller.eggError == nil, let url = controller.pendingEggImport {
            controller.pendingEggImport = nil
            await Task.yield()
            do { incoming = try EggPack.load(url) } catch { problem = error.localizedDescription }
        }
    }
      .sheet(isPresented: $showOptions) { EggOptionsSheet(controller: controller) }
      .sheet(item: $editing) { egg in
        EggEditor(controller: controller, original: egg) {
          notice = "已保存 · " + (controller.eggsEnabled ? "按当前模式匹配关键词" : "开启彩蛋后可自动触发")
        }
      }
      .alert(
        "无法完成操作", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })
      ) {
        Button("好") {}
      } message: {
        Text(problem ?? "")
      }
      .alert(
        "删除彩蛋？", isPresented: Binding(get: { removal != nil }, set: { if !$0 { removal = nil } }),
        presenting: removal
      ) { e in
        Button("取消", role: .cancel) {}
        Button("删除", role: .destructive) {
          do {
            try controller.saveEggs(EggPack(items.filter { $0.id != e.id }))
            notice = "已删除彩蛋，未改动原始图片"
          } catch { problem = error.localizedDescription }
        }
      } message: { e in
        Text("移除「\(e.keywords[0])」和本机彩蛋包内的图片副本。")
      }
      .sheet(isPresented: Binding(get: { incoming != nil }, set: { if !$0 { incoming = nil } })) {
        importReview
      }
  }
  private func row(_ e: Egg) -> some View {
    let tone = Color(hex: e.color)
    return HStack(spacing: 14) {
      EggPicture(data: e.images[0]).frame(width: 76, height: 76).background(tone.opacity(0.17))
        .clipShape(RoundedRectangle(cornerRadius: 12))
      VStack(alignment: .leading, spacing: 6) {
        Text(e.keywords.joined(separator: "  /  ")).font(.headline).lineLimit(1)
        if !e.caption.isEmpty { Text(e.caption).lineLimit(1).foregroundStyle(.secondary) }
        HStack {
          Circle().fill(tone).frame(width: 8, height: 8)
          Text("\(e.images.count) 张图片  ·  \(e.seconds) 秒").font(.caption).foregroundStyle(
            .secondary)
        }
      }.frame(maxWidth: .infinity, alignment: .leading)
      Button {
        controller.previewEgg(e)
      } label: {
        Label("预览", systemImage: "play.fill")
      }
      Button("编辑") { editing = e }
      Button {
        removal = e
      } label: {
        Image(systemName: "trash")
      }.help("删除彩蛋")
    }.padding(12).background(.background, in: RoundedRectangle(cornerRadius: 14)).overlay(
      RoundedRectangle(cornerRadius: 14).stroke(tone.opacity(0.32)))
  }
  private var importReview: some View {
    let added = additions
    return VStack(alignment: .leading, spacing: 16) {
      Text("导入彩蛋包").font(.title2.bold())
      Text(
        "将新增 \(added.count) 条，跳过 \((incoming?.items.count ?? 0)-added.count) 条关键词冲突项。不会修改开关或覆盖已有内容。"
      )
      List(added) { e in
        HStack {
          EggPicture(data: e.images[0]).frame(width: 44, height: 44)
          Text(e.keywords.joined(separator: " / ")).lineLimit(1)
          Spacer()
          Text("\(e.images.count) 张").foregroundStyle(.secondary)
          Button("预览") { controller.previewEgg(e) }.buttonStyle(.bordered).controlSize(.small)
            .accessibilityLabel("预览\(e.keywords[0])")
        }
      }.overlay { if added.isEmpty { Text("没有可新增的彩蛋").foregroundStyle(.secondary) } }
      HStack {
        Spacer()
        Button("取消") { incoming = nil }.keyboardShortcut(.cancelAction)
        Button("确认导入") {
          incoming = nil
          do {
            try controller.saveEggs(EggPack(items + added))
            notice = "已导入 \(added.count) 条彩蛋"
          } catch { problem = error.localizedDescription }
        }.disabled(added.isEmpty).keyboardShortcut(.defaultAction)
      }
    }.padding(24).frame(width: 530, height: 440)
  }
  private func importPack() {
    let p = NSOpenPanel()
    p.allowedContentTypes = [.json]
    p.prompt = "查看彩蛋包"
    guard p.runModal() == .OK, let url = p.url else { return }
    do { incoming = try EggPack.load(url) } catch { problem = error.localizedDescription }
  }
  private func exportPack() {
    let p = NSSavePanel()
    p.allowedContentTypes = [.json]
    p.nameFieldStringValue = "SymbolNotch-彩蛋包.json"
    p.message = "将导出全部关键词、文案和图片原始数据，可能含拍摄位置等元数据。请确认有权分享。"
    guard p.runModal() == .OK, let url = p.url else { return }
    do {
      guard
        url.resolvingSymlinksInPath().deletingLastPathComponent()
          != controller.eggURL.resolvingSymlinksInPath().deletingLastPathComponent()
      else { throw LibraryIssue("请将备份存放在应用配置目录外。") }
      try controller.eggs.save(url)
      notice = "已导出 \(items.count) 条彩蛋，包含原图"
    } catch { problem = error.localizedDescription }
  }
}

private struct EggEditor: View {
  @ObservedObject var controller: AppController
  @Environment(\.dismiss) var dismiss
  @State private var draft: Egg
  @State private var words: String
  @State private var problem = ""
  let done: () -> Void
  init(controller: AppController, original: Egg, done: @escaping () -> Void) {
    self.controller = controller
    self.done = done
    _draft = State(initialValue: original)
    _words = State(initialValue: original.keywords.joined(separator: "，"))
  }
  private var colorBinding: Binding<Color> {
    Binding(
      get: { Color(hex: draft.color) },
      set: { color in
        if let c = NSColor(color).usingColorSpace(.sRGB) {
          let rgb = [c.redComponent, c.greenComponent, c.blueComponent].map {
            Int((min(1, max(0, $0)) * 255).rounded())
          }
          draft.color = String(format: "#%02X%02X%02X", rgb[0], rgb[1], rgb[2])
        }
      })
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text(controller.eggs.items.contains { $0.id == draft.id } ? "编辑彩蛋" : "新增彩蛋").font(
        .title2.bold())
      TextField("关键词，用逗号分隔，例如：猫咪，小橘", text: $words).textFieldStyle(.roundedBorder)
      Text("第一个关键词是标题。彩蛋开启时，完整命中优先于同名符号。").font(.caption).foregroundStyle(.secondary)
      TextField("配一句话（选填，最多 80 字）", text: $draft.caption, axis: .vertical).lineLimit(2...3)
        .textFieldStyle(.roundedBorder)
      HStack {
        ColorPicker("背景色", selection: colorBinding, supportsOpacity: false)
        Spacer()
        Stepper("停留 \(draft.seconds) 秒", value: $draft.seconds, in: 2...15).fixedSize()
      }
      Divider()
      HStack {
        Text("图片  \(draft.images.count) / 12").font(.headline)
        Spacer()
        Button("添加图片…", action: chooseImages).disabled(draft.images.count >= 12)
      }
      ScrollView(.horizontal) {
        HStack(spacing: 8) {
          ForEach(draft.images.indices, id: \.self) { i in
            EggPicture(data: draft.images[i]).frame(width: 100, height: 105).background(
              Color(hex: draft.color).opacity(0.22)
            ).clipShape(RoundedRectangle(cornerRadius: 9))
              .overlay(alignment: .topTrailing) {
                Button {
                  draft.images.remove(at: i)
                } label: {
                  Image(systemName: "xmark.circle.fill").symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black.opacity(0.7)).font(.title2)
                }.buttonStyle(.plain).padding(3)
              }
          }
        }
      }.frame(height: 116).overlay {
        if draft.images.isEmpty {
          Button("选择 PNG、JPEG 或 GIF，可多选", action: chooseImages).buttonStyle(.link)
        }
      }
      Text("每张最多 8 MB，多张随机展示。保存本地副本，原文件不受影响。").font(.caption).foregroundStyle(.secondary)
      if !problem.isEmpty { Text(problem).foregroundStyle(.red).font(.callout).lineLimit(2) }
      HStack {
        Button("预览") { apply(preview: true) }
        Spacer()
        Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
        Button("保存") { apply(preview: false) }.keyboardShortcut(.defaultAction)
      }
    }.padding(24).frame(width: 548)
  }
  private func chooseImages() {
    let p = NSOpenPanel()
    p.allowedContentTypes = [.png, .jpeg, .gif]
    p.allowsMultipleSelection = true
    guard p.runModal() == .OK else { return }
    do {
      guard draft.images.count + p.urls.count <= 12 else { throw LibraryIssue("每条最多 12 张图片。") }
      var images = draft.images
      for url in p.urls {
        let data = try EggPack.read(url, limit: EggPack.imageLimit)
        try EggPack.checkImage(data)
        images.append(data)
      }
      draft.images = images
      problem = ""
    } catch { problem = error.localizedDescription }
  }
  private func apply(preview: Bool) {
    draft.keywords = words.split(whereSeparator: { $0 == "," || $0 == "，" }).map {
      $0.trimmingCharacters(in: .whitespaces)
    }
    do {
      try EggPack([draft]).validate()
      if preview {
        problem = ""
        controller.previewEgg(draft)
        return
      }
      var pack = controller.eggs
      if let i = pack.items.firstIndex(where: { $0.id == draft.id }) {
        pack.items[i] = draft
      } else {
        pack.items.append(draft)
      }
      try controller.saveEggs(pack)
      done()
      dismiss()
    } catch { problem = error.localizedDescription }
  }
}

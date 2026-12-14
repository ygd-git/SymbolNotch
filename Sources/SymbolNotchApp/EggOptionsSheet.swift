import SwiftUI
import SymbolNotchCore

extension EggMatchMode {
    var label: String {
        switch self {
        case .smart: "智能匹配"
        case .exact: "精确匹配"
        case .contains: "包含匹配"
        }
    }
    var hint: String {
        switch self {
        case .smart: "支持中英文混排。比如「聊聊 OpenAI」可以命中，但 magic 不会触发 AGI。"
        case .exact: "整段文字须等于一个关键词或别名，忽略首尾空白和大小写。"
        case .contains: "文字里出现关键词就触发，包括其他英文单词中的片段。"
        }
    }
}

struct EggOptionsSheet: View {
    @ObservedObject var controller: AppController
    @Environment(\.dismiss) private var dismiss
    @State private var draft: EggOptions
    @State private var sample = ""
    init(controller: AppController) {
        self.controller = controller
        _draft = State(initialValue: controller.eggOptions)
    }
    private var previewItems: [Egg] {
        if sample.isEmpty { return Array(controller.eggs.items.prefix(draft.pageLimit)) }
        return controller.testEggs(sample, options: draft)
    }
    private func group<Content: View>(_ title: String, icon: String, @ViewBuilder content: () -> Content)
        -> some View
    {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon).font(.headline)
            content()
        }.frame(maxWidth: .infinity, alignment: .leading).padding(14)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.primary.opacity(0.08)))
    }
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label("匹配与触发保护", systemImage: "slider.horizontal.3").font(.title3.bold())
                Spacer()
                Button("恢复默认") { draft = EggOptions() }.buttonStyle(.link)
            }.padding(.horizontal, 22).frame(height: 54)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 13) {
                    group("关键词识别", icon: "text.magnifyingglass") {
                        Picker("匹配方式", selection: $draft.mode) {
                            ForEach(EggMatchMode.allCases, id: \.self) { Text($0.label).tag($0) }
                        }.labelsHidden().pickerStyle(.segmented)
                        Text(draft.mode.hint).font(.callout).foregroundStyle(.secondary).fixedSize(
                            horizontal: false, vertical: true)
                        HStack {
                            Stepper(
                                "最多匹配 \(draft.maxCharacters) 字", value: $draft.maxCharacters, in: 40...500,
                                step: 20
                            ).fixedSize()
                            Spacer()
                            Toggle("忽略网址", isOn: $draft.ignoreURLs)
                        }
                    }
                    group("触发保护 · 仅影响彩蛋", icon: "shield") {
                        HStack {
                            Toggle("频繁复制时暂停彩蛋", isOn: $draft.burstProtection)
                            Spacer()
                            Stepper(
                                draft.repeatSeconds == 0 ? "同一彩蛋不冷却" : "同一彩蛋冷却 \(draft.repeatSeconds) 秒",
                                value: $draft.repeatSeconds, in: 0...120
                            ).fixedSize()
                        }
                        Divider()
                        HStack {
                            Stepper("\(draft.burstWindow) 秒内", value: $draft.burstWindow, in: 1...10).fixedSize()
                            Spacer()
                            Stepper("复制 \(draft.burstCount) 次", value: $draft.burstCount, in: 2...10).fixedSize()
                            Spacer()
                            Stepper("静默 \(draft.quietSeconds) 秒", value: $draft.quietSeconds, in: 1...60)
                                .fixedSize()
                        }.disabled(!draft.burstProtection)
                    }
                    group("多条命中 · 按出现顺序播放一轮", icon: "rectangle.stack") {
                        HStack {
                            Stepper(
                                draft.pageLimit == 1 ? "仅展示首个命中" : "最多展示 \(draft.pageLimit) 张",
                                value: $draft.pageLimit, in: 1...8
                            ).fixedSize()
                            Spacer()
                            Stepper("每张停留 \(draft.interval) 秒", value: $draft.interval, in: 2...10).fixedSize()
                                .disabled(draft.pageLimit == 1)
                        }
                        Text("单条命中使用彩蛋自己的时长。多条时悬停暂停，点击圆点切换。")
                            .font(.callout).foregroundStyle(.secondary).fixedSize(
                                horizontal: false, vertical: true)
                    }
                }.toggleStyle(.switch).controlSize(.small).padding(.horizontal, 20).padding(.vertical, 14)
            }.background(.primary.opacity(0.035))
            Divider()
            HStack {
                TextField("试一段文字，留空预览列表前几项", text: $sample).textFieldStyle(.roundedBorder)
                    .onSubmit {
                        if !previewItems.isEmpty {
                            controller.previewGroup(previewItems, interval: draft.interval)
                        }
                    }
                Button(sample.isEmpty ? "预览轮播" : "预览命中 · \(previewItems.count)") {
                    controller.previewGroup(previewItems, interval: draft.interval)
                }.disabled(previewItems.isEmpty)
            }.padding(.horizontal, 20).padding(.top, 12)
            HStack {
                Text("预览不计冷却，也不会开启监听。").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("保存") {
                    controller.eggOptions = draft.checked
                    dismiss()
                }.buttonStyle(.borderedProminent)
            }.padding(.horizontal, 20).padding(.vertical, 12)
        }.frame(width: 548, height: 590)
    }
}

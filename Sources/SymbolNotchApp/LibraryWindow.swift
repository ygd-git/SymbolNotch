import ServiceManagement
import SwiftUI
import SymbolNotchCore
import UniformTypeIdentifiers

private enum LibrarySheet: Identifiable {
    case edit(SymbolEntry?)
    case bulk
    var id: String {
        switch self {
        case .edit(let e): return "edit:" + (e?.id ?? "new")
        case .bulk: return "import"
        }
    }
}

struct LibraryWindow: View {
    @ObservedObject var controller: AppController
    @State private var category: SymbolCategory?
    @State private var general = false
    @State private var query = ""
    @State private var selected = "∪"
    @State private var sheet: LibrarySheet?
    @State private var notice = ""
    @State private var problem: String?
    @State private var removal: SymbolEntry?
    private let categories: [(SymbolCategory, String, String)] = [
        (.setTheory, "集合关系", "circle.circle"), (.quantifier, "量词", "checklist"),
        (.logic, "逻辑运算", "arrow.triangle.branch"),
        (.comparison, "比较关系", "lessthan"), (.aggregate, "聚合与区间", "sum"),
        (.sql, "SQL 图解", "tablecells"), (.custom, "我的自定义", "person.crop.circle"),
    ]
    private var visible: [SymbolEntry] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return controller.catalog.filter { e in
            (category == nil || (category == .custom ? e.isCustom : e.category == category))
                && (term.isEmpty
                    || ([e.symbol, e.category.rawValue, e.name, e.reading, e.plainMeaning, e.codeExample, e.businessExample]
                        + e.matchTokens).contains { $0.localizedCaseInsensitiveContains(term) })
        }
    }
    private var current: SymbolEntry? { visible.first { $0.symbol == selected } ?? visible.first }
    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            if controller.showingEggs {
                EggLab(controller: controller)
            } else if controller.showingAbout {
                AboutPane(center: controller.updates)
            } else if general {
                GeneralPane(controller: controller)
            } else {
                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        Text("符号库").font(.title2.bold())
                        Text("\(visible.count) 项").foregroundStyle(.secondary)
                        Spacer()
                        Button {
                            exportBackup()
                        } label: {
                            Label("导出备份", systemImage: "square.and.arrow.up")
                        }.disabled(controller.customEntries.isEmpty).help("导出所有自定义词条与内置覆盖项为 JSON")
                        Button {
                            sheet = .bulk
                        } label: {
                            Label("批量导入", systemImage: "square.and.arrow.down")
                        }
                        Button {
                            sheet = .edit(nil)
                        } label: {
                            Label("新增符号", systemImage: "plus")
                        }.buttonStyle(.borderedProminent).keyboardShortcut("n")
                    }.padding(.horizontal, 20).frame(height: 64)
                    Divider()
                    HStack(spacing: 0) {
                        column.frame(width: 270)
                        Divider()
                        if let entry = current {
                            detail(entry).id(entry.id)
                        } else {
                            ContentUnavailableView(
                                "没有匹配的符号", systemImage: "magnifyingglass",
                                description: Text("试试其他关键词，或点击右上角新增、导入。")
                            ).frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                    Divider()
                    HStack {
                        Image(
                            systemName: controller.libraryError == nil
                                ? "internaldrive" : "exclamationmark.triangle")
                        Text(
                            controller.libraryError
                                ?? (notice.isEmpty ? "本机词库 · \(controller.customEntries.count) 条自定义" : notice)
                        ).lineLimit(2)
                        Spacer()
                        Button("打开 JSON") { controller.openCustomDictionary() }
                        Button("重载") {
                            controller.reloadCatalog()
                            notice = "已重新读取本机词库"
                        }
                    }.font(.caption).foregroundStyle(.secondary).buttonStyle(.link).padding(.horizontal, 18).frame(
                        height: 38)
                }
            }
        }.background(Color(nsColor: .windowBackgroundColor))
            .sheet(item: $sheet) { mode in
                switch mode {
                case .edit(let entry): EntryForm(controller: controller, entry: entry, done: finished)
                case .bulk: ImportSheet(controller: controller, done: finished)
                }
            }
            .alert("操作未完成", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
                Button("好") {}
            } message: {
                Text(problem ?? "")
            }
            .alert(
                "移除自定义内容？", isPresented: Binding(get: { removal != nil }, set: { if !$0 { removal = nil } }),
                presenting: removal
            ) { e in
                Button("取消", role: .cancel) {}
                Button("确认移除", role: .destructive) {
                    do {
                        try controller.commit([], removing: e.symbol)
                        notice = "已移除 \(e.symbol) 的自定义内容"
                    } catch { problem = error.localizedDescription }
                }
            } message: { e in
                Text("将移除「\(e.symbol) \(e.name)」。如有内置版本，将自动恢复。")
            }
    }
    private func finished(_ symbol: String, _ message: String) {
        sheet = nil
        category = .custom
        query = ""
        selected = symbol
        notice = message
    }
    private func exportBackup() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "SymbolNotch-自定义词库.json"
        panel.message = "包含所有新增符号和对内置词条的修改。可从「批量导入」恢复。"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            guard url.standardizedFileURL != CustomSymbolStore.defaultConfigURL.standardizedFileURL else {
                throw LibraryIssue("请另选备份位置。")
            }
            try CustomSymbolStore.encode(controller.customEntries).write(to: url, options: .atomic)
            notice = "已导出 \(controller.customEntries.count) 条自定义词条"
        } catch { problem = error.localizedDescription }
    }
    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 9) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 38, height: 38)
                VStack(alignment: .leading, spacing: 2) {
                    Text("SymbolNotch").font(.system(size: 14, weight: .bold, design: .rounded))
                    Text("符号速查  /  \(controller.updates.installed)").font(.caption).foregroundStyle(.secondary)
                }
            }.padding(.vertical, 19).padding(.leading, 3)
            navItem(nil, "全部符号", "square.grid.2x2")
            Text("分类").font(.caption.bold()).foregroundStyle(.secondary).padding(.top, 18).padding(.horizontal, 10)
                .padding(.bottom, 3)
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(categories, id: \.0) { key, title, icon in navItem(key, title, icon) }
                }
            }.scrollBounceBehavior(.basedOnSize).frame(maxHeight: 270)
            Spacer()
            Button {
                controller.showingAbout = false
                controller.showingEggs = true
                general = false
            } label: {
                HStack {
                    Label("彩蛋实验室", systemImage: "sparkles")
                    Spacer()
                    if controller.eggsEnabled { Circle().fill(.orange).frame(width: 6,height: 6) }
                }.padding(10).background(.primary.opacity(controller.showingEggs ? 0.09 : 0), in: RoundedRectangle(cornerRadius: 8)).contentShape(Rectangle())
            }.buttonStyle(.plain)
            Button {
                controller.showingEggs = false
                controller.showingAbout = false
                general = true
            } label: {
                Label("通用设置", systemImage: "gearshape").frame(maxWidth: .infinity, alignment: .leading).padding(10)
                    .background(.primary.opacity(general && !controller.showingEggs && !controller.showingAbout ? 0.09 : 0), in: RoundedRectangle(cornerRadius: 8))
                    .contentShape(Rectangle())
            }.buttonStyle(.plain)
            Button {
                general = false
                controller.showAbout()
            } label: {
                Label("关于与反馈", systemImage: "info.circle").frame(maxWidth: .infinity, alignment: .leading).padding(10)
                    .background(.primary.opacity(controller.showingAbout ? 0.09 : 0), in: RoundedRectangle(cornerRadius: 8))
                    .contentShape(Rectangle())
            }.buttonStyle(.plain)
            Divider()
            HStack {
                Circle().fill(controller.monitoringActive ? .green : .gray).frame(width: 7, height: 7)
                Text(controller.isMonitoring ? (controller.monitoringActive ? "正在监听" : "未触发") : "已暂停").font(.callout).help(controller.monitoringLabel)
                Spacer()
                Toggle("监听", isOn: $controller.isMonitoring).labelsHidden().toggleStyle(.switch).controlSize(.mini)
            }.padding(9)
        }.padding(.horizontal, 11).padding(.bottom, 8).frame(width: 179).background(.primary.opacity(0.035))
    }
    private func navItem(_ key: SymbolCategory?, _ title: String, _ icon: String) -> some View {
        let active = !controller.showingEggs && !controller.showingAbout && !general && category == key
        let count = controller.catalog.filter { key == nil || (key == .custom ? $0.isCustom : $0.category == key) }
            .count
        return Button {
            controller.showingEggs = false
            controller.showingAbout = false
            category = key
            general = false
            query = ""
            selected = key == nil ? "∪" : ""
            notice = ""
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon).frame(width: 18).foregroundStyle(
                    active ? Color.accentColor : Color.secondary)
                Text(title).fontWeight(active ? .semibold : .regular)
                Spacer()
                Text(String(count)).monospacedDigit().font(.caption).foregroundStyle(.secondary)
            }.padding(.horizontal, 10).frame(height: 35).background(
                Color.accentColor.opacity(active ? 0.14 : 0), in: RoundedRectangle(cornerRadius: 8)
            ).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
    private var column: some View {
        let list = visible
        let key = list.first { $0.symbol == selected }?.symbol ?? list.first?.symbol
        return VStack(spacing: 0) {
            HStack {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("搜索符号、名称或代码", text: $query).textFieldStyle(.plain)
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }.buttonStyle(.plain)
                }
            }.padding(9).background(.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 8)).padding(12)
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(list) { e in
                            let active = key == e.symbol
                            let tint = Color(hex: e.accentHex)
                            Button {
                                selected = e.symbol
                                notice = ""
                            } label: {
                                HStack(spacing: 11) {
                                    Text(e.symbol).font(
                                        .system(size: e.symbol.count > 2 ? 12 : 21, weight: .semibold)
                                    ).lineLimit(1).minimumScaleFactor(0.6).frame(width: e.category == .sql ? 105 : 44, height: 38)
                                        .foregroundStyle(tint).background(
                                            Color(hex: "#131C2A"), in: RoundedRectangle(cornerRadius: 9))
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(e.name).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                                        Text(e.isCustom ? "自定义" : e.category.rawValue).font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer(minLength: 0)
                                    if active {
                                        Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(
                                            Color.accentColor)
                                    }
                                }.padding(8).background(
                                    Color.accentColor.opacity(active ? 0.12 : 0),
                                    in: RoundedRectangle(cornerRadius: 10)
                                ).contentShape(Rectangle())
                            }.buttonStyle(.plain).id(e.symbol)
                        }
                    }.padding(.horizontal, 9).padding(.bottom, 12)
                }.onChange(of: key, initial: true) { _, new in if let new { proxy.scrollTo(new, anchor: .center) }
                }
            }
        }.background(Color(nsColor: .controlBackgroundColor).opacity(0.65))
    }
    private func detail(_ entry: SymbolEntry) -> some View {
        let tint = Color(hex: entry.accentHex)
        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text(entry.isCustom ? "我的自定义" : "内置  /  \(entry.category.rawValue)").foregroundStyle(
                        .secondary
                    ).font(.callout)
                    Spacer()
                    Button {
                        sheet = .edit(entry)
                    } label: {
                        Label("编辑", systemImage: "pencil")
                    }
                    if entry.isCustom {
                        Button {
                            removal = entry
                        } label: {
                            Image(systemName: "trash")
                        }.help("移除自定义内容")
                    }
                }
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(entry.symbol).font(
                            .system(size: entry.category == .sql ? 19 : (entry.symbol.count > 2 ? 23 : 39), weight: .medium, design: .rounded)
                        ).lineLimit(2).minimumScaleFactor(0.55).foregroundStyle(tint)
                        Text(entry.name).font(.title2.bold()).foregroundStyle(.white)
                        Text(entry.reading).font(.callout).foregroundStyle(.white.opacity(0.7))
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    SymbolDiagramView(hit: SymbolHit(entry: entry))
                }.padding(17).background(
                    LinearGradient(
                        colors: [Color(hex: "#101622"), Color(hex: "#17293B")], startPoint: .leading,
                        endPoint: .trailing), in: RoundedRectangle(cornerRadius: 16))
                VStack(alignment: .leading, spacing: 8) {
                    Text("含义").font(.headline)
                    Text(entry.plainMeaning).lineSpacing(4).font(.system(size: 15)).textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !entry.codeExample.isEmpty {
                    VStack(alignment: .leading, spacing: 9) {
                        Text("代码对照").font(.headline)
                        Text(entry.codeExample).font(.system(size: 13, design: .monospaced)).textSelection(
                            .enabled
                        ).padding(12).frame(maxWidth: .infinity, alignment: .leading).background(
                            .primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 9))
                    }
                }
                if !entry.businessExample.isEmpty && entry.businessExample != entry.codeExample {
                    Text(entry.businessExample).lineSpacing(3).foregroundStyle(.secondary).textSelection(.enabled)
                }
                Divider()
                HStack {
                    Button {
                        controller.copyAndPreview(entry)
                        notice = "已复制 \(entry.symbol)"
                    } label: {
                        Label("复制符号", systemImage: "doc.on.doc")
                    }.buttonStyle(.borderedProminent)
                    Button {
                        controller.previewEntry(entry)
                    } label: {
                        Label("顶部预览", systemImage: "macbook")
                    }
                }.controlSize(.large)
            }.padding(22).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct GeneralPane: View {
    @ObservedObject var controller: AppController
    @State private var login = SMAppService.mainApp.status
    @State private var loginError = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("通用设置").font(.title2.bold()).padding(.horizontal, 22).frame(height: 64)
            Divider()
            Form {
                Section("启动与识别") {
                    Toggle(
                        "登录 Mac 时启动",
                        isOn: Binding(
                            get: { login == .enabled || login == .requiresApproval },
                            set: { enabled in changeLogin(enabled) }))
                    if login == .requiresApproval {
                        Button("前往系统设置批准登录项") { SMAppService.openSystemSettingsLoginItems() }
                    }
                    if !loginError.isEmpty { Text(loginError).foregroundStyle(.red) }
                    Toggle("启用自动识别（总开关）", isOn: $controller.isMonitoring)
                }
                Section("触发方式") {
                    Toggle("复制文字触发", isOn: $controller.copyEnabled)
                    Toggle("选中文字触发", isOn: $controller.selectionEnabled)
                    if controller.selectionEnabled {
                        Picker("划词延迟", selection: $controller.selectionDelay) {
                            ForEach([150, 300, 500, 800], id: \.self) { Text("\($0) ms").tag($0) }
                        }.pickerStyle(.segmented)
                        if !controller.selectionTrusted {
                            HStack {
                                Label("划词待授权", systemImage: "lock").foregroundStyle(.orange)
                                Spacer()
                                Button("前往辅助功能设置") {
                                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") { NSWorkspace.shared.open(url) }
                                }
                                Button("重新检查") { controller.refreshPermission() }
                            }
                        } else {
                            Label("辅助功能已授权", systemImage: "checkmark.circle").foregroundStyle(.green)
                        }
                    }
                    Text("划词默认关闭。开启需授权辅助功能；仅读取前台应用提供的选中文本，不模拟复制、不改写剪贴板。不支持划词的应用请用复制。")
                        .font(.callout).foregroundStyle(.secondary)
                    if !controller.monitoringActive { Text(controller.monitoringLabel).foregroundStyle(.orange) }
                    Toggle("识别 SQL 关键词", isOn: $controller.allowSQL)
                    Toggle("识别短公式与 SQL 片段", isOn: $controller.allowShortFormula)
                    Text("仅本机匹配，限单行 40 字，不保存选文或剪贴板历史。关闭短公式后仍可查单个符号、区间和已启用的 SQL 关键词。").font(.callout).foregroundStyle(
                        .secondary)
                }
                Section("顶部提示卡") {
                    Picker("停留时长", selection: $controller.displayDuration) {
                        ForEach([3.0, 5.0, 8.0], id: \.self) { Text("\(Int($0)) 秒").tag($0) }
                    }.pickerStyle(.segmented)
                    Picker("卡片大小", selection: $controller.cardScale) {
                        Text("紧凑").tag(0.88)
                        Text("标准").tag(1.0)
                        Text("宽大").tag(1.18)
                    }.pickerStyle(.segmented)
                    Picker("文字大小", selection: $controller.largeText) {
                        Text("标准").tag(false)
                        Text("大字").tag(true)
                    }.pickerStyle(.segmented)
                    Toggle("鼠标悬停时暂停倒计时", isOn: $controller.hoverPause)
                    Button("预览提示卡") { controller.previewSymbol(text: "A ⊇ B") }
                }
            }.formStyle(.grouped)
        }.onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            login = SMAppService.mainApp.status
            controller.refreshPermission()
        }
    }
    private func changeLogin(_ enabled: Bool) {
        loginError = ""
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch { loginError = "无法更改登录项：\(error.localizedDescription) 建议先将应用放到「应用程序」目录。" }
        login = SMAppService.mainApp.status
    }
}

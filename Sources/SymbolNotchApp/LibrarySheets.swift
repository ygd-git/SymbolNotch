import SwiftUI
import SymbolNotchCore
import UniformTypeIdentifiers

struct EntryForm: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var controller: AppController
    let entry: SymbolEntry?
    let done: (String, String) -> Void
    @State private var symbol: String
    @State private var name: String
    @State private var reading: String
    @State private var meaning: String
    @State private var code: String
    @State private var example: String
    @State private var diagram: DiagramKind
    @State private var color: Color
    @State private var failure = ""
    init(controller: AppController, entry: SymbolEntry?, done: @escaping (String, String) -> Void) {
        self.controller = controller
        self.entry = entry
        self.done = done
        _symbol = State(initialValue: entry?.symbol ?? "")
        _name = State(initialValue: entry?.name ?? "")
        _reading = State(initialValue: entry?.reading ?? "")
        _meaning = State(initialValue: entry?.plainMeaning ?? "")
        _code = State(initialValue: entry?.codeExample ?? "")
        _example = State(initialValue: entry?.businessExample ?? "")
        _diagram = State(initialValue: entry?.diagram ?? .customBadge)
        _color = State(initialValue: Color(hex: entry?.accentHex ?? "#38BDF8"))
    }
    private var templates: [DiagramKind] {
        let sqlTemplate = diagram == .sql || SQLCatalog.entries.contains { $0.symbol == symbol }
        return DiagramKind.allCases.filter { $0 != .dynamicInterval && ($0 != .sql || sqlTemplate) }
    }
    private var draft: SymbolEntry {
        let rgb = NSColor(color).usingColorSpace(.sRGB) ?? .systemBlue
        let hex = String(
            format: "#%02X%02X%02X", Int((rgb.redComponent * 255).rounded()),
            Int((rgb.greenComponent * 255).rounded()), Int((rgb.blueComponent * 255).rounded()))
        let key = symbol.trimmingCharacters(in: .whitespacesAndNewlines)
        let aliases = entry?.matchTokens.filter { $0 != entry?.symbol && $0 != key } ?? []
        return SymbolEntry(
            id: "custom-" + key, symbol: key, matchTokens: [key] + aliases,
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            reading: reading.isEmpty ? "自定义符号" : reading, category: .custom, diagram: diagram,
            plainMeaning: meaning.trimmingCharacters(in: .whitespacesAndNewlines), codeExample: code,
            businessExample: example, accentHex: hex, isCustom: true)
    }
    private var issue: String? {
        let item = draft
        if let error = CustomSymbolStore.validationError(item) { return error }
        if controller.catalog.contains(where: {
            $0.symbol != entry?.symbol && $0.matchTokens.contains(item.symbol)
        }) {
            return "该符号或别名已存在，请从列表中选择并编辑。"
        }
        return nil
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(entry == nil ? "新增符号" : "编辑符号").font(.title2.bold())
            HStack(alignment: .top, spacing: 20) {
                VStack(spacing: 14) {
                    SymbolDiagramView(hit: SymbolHit(entry: draft))
                    Picker("图解模板", selection: $diagram) {
                        ForEach(templates, id: \.self) {
                            Text($0.title).tag($0)
                        }
                    }.labelsHidden().frame(width: 154)
                    ColorPicker("主题色", selection: $color, supportsOpacity: false)
                    Button("顶部预览") { controller.previewEntry(draft) }.disabled(issue != nil)
                }.frame(width: 154)
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 12) {
                    GridRow {
                        Text("符号")
                        TextField("如 ⊕", text: $symbol).disabled(entry?.isCustom == false)
                    }
                    GridRow {
                        Text("名称")
                        TextField("如 异或", text: $name)
                    }
                    GridRow {
                        Text("含义")
                        TextField("用一句话说明含义", text: $meaning, axis: .vertical).lineLimit(2...4)
                    }
                    GridRow {
                        Text("读法")
                        TextField("选填", text: $reading)
                    }
                    GridRow {
                        Text("代码")
                        TextField("选填，如 a ^ b", text: $code)
                    }
                    GridRow {
                        Text("例子")
                        TextField("选填，业务场景或表达式", text: $example, axis: .vertical).lineLimit(1...2)
                    }
                }.textFieldStyle(.roundedBorder)
            }
            if entry?.isCustom == false {
                Text("修改将保存为自定义版本，移除后可恢复内置词条。").font(.callout).foregroundStyle(.secondary)
            }
            Divider()
            HStack {
                if !failure.isEmpty {
                    Text(failure).foregroundStyle(.red).lineLimit(3)
                } else if let issue {
                    Text(issue).foregroundStyle(.secondary)
                }
                Spacer()
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("保存") {
                    do {
                        let item = draft
                        try controller.commit([item], removing: entry?.symbol)
                        done(item.symbol, "已保存 \(item.symbol) · 立即生效")
                    } catch { failure = error.localizedDescription }
                }.keyboardShortcut(.defaultAction).disabled(issue != nil)
            }
        }.padding(24).frame(width: 620)
    }
}

struct ImportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var controller: AppController
    let done: (String, String) -> Void
    @State private var text = ""
    @State private var rows = [ImportRow]()
    @State private var overwrite = false
    @State private var failure = ""
    @State private var preview = false
    private var plan: ImportPlan { ImportPlan(rows: rows, catalog: controller.catalog, overwrite: overwrite) }
    private static let example = """
        | 符号 | 名称 | 含义 | 代码示例 |
        | --- | --- | --- | --- |
        | ⊕ | 异或 | 两个条件恰好一个成立。 | a ^ b |
        | ∞ | 无穷大 | 没有有限的上界。 | Double.POSITIVE_INFINITY |
        """
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text(preview ? "确认导入" : "批量导入符号").font(.title2.bold())
                Spacer()
                if !preview {
                    if text.isEmpty {
                        Button("填入示例") {
                            text = Self.example
                            failure = ""
                        }
                    }
                    Button {
                        openFile()
                    } label: {
                        Label("选择文件…", systemImage: "folder")
                    }
                }
            }
            if preview {
                previewView(plan)
            } else {
                Text("粘贴 Markdown 表格或 Excel 单元格，或选择 JSON、CSV、TSV、Markdown 文件。")
                Text("列顺序：符号、名称、含义、代码示例（选填）。支持带表头的表格。")
                    .font(.callout).foregroundStyle(.secondary)
                TextEditor(text: $text).font(.system(.body, design: .monospaced)).scrollContentBackground(.hidden)
                    .padding(10).background(
                        Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 9)
                    )
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(.secondary.opacity(0.3)))
                    .onChange(of: text) { _, _ in failure = "" }
                HStack {
                    Text("预览不会写入词库").foregroundStyle(.secondary)
                    Spacer()
                    Button("从剪贴板粘贴") {
                        guard let value = NSPasteboard.general.string(forType: .string) else {
                            failure = "剪贴板中没有可导入的文本"
                            return
                        }
                        text = value
                    }
                }
            }
            if !failure.isEmpty { Text(failure).foregroundStyle(.red).lineLimit(3) }
            Divider()
            HStack {
                if preview {
                    Button("返回修改") {
                        preview = false
                        failure = ""
                    }
                }
                Spacer()
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                if preview {
                    let changes = plan.changes
                    Button("导入 \(changes.count) 条") {
                        guard let first = changes.first else { return }
                        do {
                            try controller.commit(changes)
                            done(first.symbol, "已导入 \(changes.count) 条，跳过 \(rows.count-changes.count) 条 · 已生效")
                        } catch { failure = error.localizedDescription }
                    }.buttonStyle(.borderedProminent).disabled(changes.isEmpty)
                } else {
                    Button("预览导入") { parse() }.keyboardShortcut(.defaultAction).disabled(text.isEmpty)
                }
            }
        }.padding(24).frame(width: 690, height: 504)
    }
    private func previewView(_ plan: ImportPlan) -> some View {
        let errors = plan.items.filter { $0.issue != nil }.count
        let duplicates = plan.items.filter { $0.duplicate && $0.issue == nil }.count
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("共 \(rows.count) 条 · 重复 \(duplicates) · 异常 \(errors)").monospacedDigit()
                Spacer()
                Picker("已有符号", selection: $overwrite) {
                    Text("跳过").tag(false)
                    Text("覆盖").tag(true)
                }.pickerStyle(.segmented).frame(width: 210)
            }
            Table(plan.items) {
                TableColumn("行 / 项") { Text(String($0.row.line)) }.width(48)
                TableColumn("符号") { Text($0.row.entry?.symbol ?? "—").font(.headline) }.width(60)
                TableColumn("名称") { Text($0.row.entry?.name ?? "—") }.width(95)
                TableColumn("含义 / 示例") { item in
                    let e = item.row.entry
                    VStack(alignment: .leading, spacing: 3) {
                        Text(e?.plainMeaning ?? "—").lineLimit(1)
                        if let code = e?.codeExample, !code.isEmpty {
                            Text(code).font(.caption.monospaced()).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }.help(
                        [e?.plainMeaning, e?.codeExample, e?.businessExample].compactMap { $0 }.joined(
                            separator: "\n"))
                }
                TableColumn("处理") { item in
                    Text(item.status).foregroundStyle(
                        item.issue != nil ? Color.red : (item.duplicate ? Color.orange : Color.green)
                    ).help(item.status)
                }.width(155)
            }
            Text("异常行不会写入。同批重复保留第一条有效记录；覆盖内置符号后可移除自定义版本恢复。")
                .font(.callout).foregroundStyle(.secondary)
        }
    }
    private func parse() {
        failure = ""
        overwrite = false
        guard text.utf8.count <= 2_000_000 else {
            failure = "内容过大，请拆分为 2 MB 以内的文件。"
            return
        }
        rows = SymbolImport.parse(text)
        guard !rows.isEmpty, rows.count <= 3000 else {
            failure = "每批请导入 1–3000 条有效数据。"
            return
        }
        preview = true
    }
    private func openFile() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes =
            [.json, .commaSeparatedText, .tabSeparatedText, .plainText]
            + ["md", "tsv"].compactMap { UTType(filenameExtension: $0) }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            guard (try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) <= 2_000_000 else {
                throw LibraryIssue("请选择不超过 2 MB 的文件。")
            }
            let data = try Data(contentsOf: url)
            guard let string = String(data: data, encoding: .utf8) else { throw LibraryIssue("请将文件保存为 UTF-8 编码。") }
            text = string
            parse()
        } catch { failure = error.localizedDescription }
    }
}

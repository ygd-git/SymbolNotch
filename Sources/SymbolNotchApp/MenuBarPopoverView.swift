import SwiftUI
import SymbolNotchCore

struct MenuBarPopoverView: View {
    @ObservedObject var controller: AppController
    @State private var searchText: String = ""

    private var filteredEntries: [SymbolEntry] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return controller.catalog }
        return controller.catalog.filter { entry in
            entry.matchTokens.contains { $0.lowercased().contains(query) } ||
            entry.category.rawValue.lowercased().contains(query) ||
            entry.name.lowercased().contains(query) ||
            entry.reading.lowercased().contains(query) ||
            entry.plainMeaning.lowercased().contains(query) ||
            entry.codeExample.lowercased().contains(query) ||
            entry.businessExample.lowercased().contains(query)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color(hex: "#22D3EE").opacity(0.18))
                        .frame(width: 28, height: 28)
                    Text("∪")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(hex: "#22D3EE"))
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text("符号岛").font(.system(size: 14, weight: .bold, design: .rounded))
                    Text("SymbolNotch · 一个正经的 macOS 办公效率工具")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    HStack(spacing: 5) {
                        Circle()
                            .fill(controller.monitoringActive ? Color.green : Color.secondary)
                            .frame(width: 6, height: 6)
                        Text(controller.monitoringLabel)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Button("预览 ∪") {
                    controller.previewSymbol(text: "∪")
                }
                .controlSize(.small)

                Toggle("", isOn: $controller.isMonitoring)
                    .toggleStyle(.switch)
                    .labelsHidden()
                    .controlSize(.small)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)

            Divider()

            // Search box
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                TextField("搜索符号、白话或 SQL（如 UNION / 区间）", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12))
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.06)))
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            // Symbol list
            ScrollView {
                LazyVStack(spacing: 4) {
                    ForEach(filteredEntries) { entry in
                        symbolRow(entry)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
            }
            .frame(maxHeight: 270)

            Divider()

            UpdateChoice(center: controller.updates)
                .padding(.horizontal, 10)

            // Settings & Custom Dictionary Footer
            VStack(spacing: 9) {
                HStack {
                    Toggle("短公式自动拆解（如 startTime ∈ D2）", isOn: $controller.allowShortFormula)
                        .font(.system(size: 11.5))
                    Spacer()
                }

                HStack {
                    Text("停留时长")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Picker("", selection: $controller.displayDuration) {
                        Text("3 秒").tag(3.0)
                        Text("5 秒").tag(5.0)
                        Text("8 秒").tag(8.0)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 155)
                    .controlSize(.small)
                }

                if controller.eggsEnabled {
                    Button { controller.eggsEnabled = false } label: {
                        Label("关闭彩蛋 · 保留符号速查", systemImage: "sparkles.slash")
                            .frame(maxWidth: .infinity)
                    }.controlSize(.small)
                }
                if let status = controller.customStatusText {
                    Text(status)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .lineLimit(1)
                }

                HStack {
                    Button { controller.checkUpdates() } label: { Label("检查更新", systemImage: "arrow.triangle.2.circlepath") }
                    Spacer()
                    Button { controller.showAbout() } label: { Label("关于与反馈", systemImage: "info.circle") }
                }.buttonStyle(.link).font(.callout)

                HStack(spacing: 8) {
                    Button { controller.showSettings() } label: {
                        Label("设置与符号库…", systemImage: "gearshape")
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)

                    Button("重载") {
                        controller.reloadCatalog()
                    }
                    .controlSize(.small)

                    Spacer()

                    Button("退出") {
                        controller.quit()
                    }
                    .controlSize(.small)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
        .frame(width: 346)
    }

    private func symbolRow(_ entry: SymbolEntry) -> some View {
        let accent = Color(hex: entry.accentHex)
        return HStack(spacing: 10) {
            Text(entry.symbol)
                .font(.system(size: entry.symbol.count > 2 ? 12 : 16, weight: .bold, design: .rounded))
                .foregroundStyle(accent)
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(width: entry.category == .sql ? 106 : 44, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(accent.opacity(0.14))
                )

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(entry.name)
                        .font(.system(size: 12.5, weight: .semibold))
                    if entry.isCustom {
                        Text("自定义")
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(accent)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(accent.opacity(0.16)))
                    }
                }
                Text(entry.plainMeaning)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            Button {
                controller.copyAndPreview(entry)
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 24)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.06)))
            }
            .buttonStyle(.plain)
            .help("复制并在顶部预览")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.primary.opacity(0.035))
        )
        .contentShape(Rectangle())
        .onTapGesture {
            controller.previewEntry(entry)
        }
    }
}

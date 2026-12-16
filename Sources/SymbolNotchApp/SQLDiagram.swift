import SwiftUI
import SymbolNotchCore

/// Examples use fixed data, never actual records or a database connection.
struct SQLDiagram: View {
    let entry: SymbolEntry
    let accent: Color
    private let muted = Color.white.opacity(0.72)

    var body: some View {
        let key = entry.symbol
        let source = entry.isCustom ? SQLCatalog.entries.first { $0.symbol == key } : entry
        if let source, let sample = SQLCatalog.example(for: source.id) {
            Group {
                if ["ASC", "DESC", "ORDER BY"].contains(key) {
                    sorting(sample.input, sample.output, label: sample.label)
                } else if key.hasSuffix(" JOIN") {
                    joins(key)
                } else if key == "COUNT" {
                    counting
                } else {
                    VStack(spacing: 7) {
                        cells(sample.input, color: muted)
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.down").font(.system(size: 10, weight: .bold))
                            Text(sample.label).font(.system(size: 11, weight: .semibold))
                        }.foregroundStyle(accent)
                        cells(sample.output, color: accent)
                    }
                }
            }
            .lineLimit(1).minimumScaleFactor(0.72)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Text(key).foregroundStyle(accent).font(.headline.monospaced()).minimumScaleFactor(0.5)
        }
    }

    private func cells(_ items: [String], color: Color) -> some View {
        HStack(spacing: 4) {
            ForEach(items.indices, id: \.self) { i in
                let item = items[i]
                Text(item).font(.system(size: item == "NULL" ? 10 : 13, weight: .semibold, design: .monospaced))
                    .foregroundStyle(item == "NULL" ? Color.orange : color)
                    .padding(.horizontal, 2).frame(maxWidth: .infinity, minHeight: 25)
                    .background(color.opacity(0.13), in: RoundedRectangle(cornerRadius: 6))
            }
        }
    }

    private func sorting(_ input: [String], _ output: [String], label: String) -> some View {
        VStack(spacing: 4) {
            Text(input.joined(separator: "   ")).font(.system(size: 11, design: .monospaced)).foregroundStyle(muted)
            HStack(alignment: .bottom, spacing: 7) {
                ForEach(output, id: \.self) { value in
                    VStack(spacing: 3) {
                        Text(value).font(.system(size: 12, weight: .bold, design: .rounded)).foregroundStyle(.white)
                        RoundedRectangle(cornerRadius: 4).fill(accent.gradient)
                            .frame(width: 28, height: CGFloat(Int(value) ?? 0) * 0.45)
                    }
                }
            }.frame(height: 56, alignment: .bottom)
            Label(label, systemImage: entry.symbol == "DESC" ? "arrow.down.right" : "arrow.up.right")
                .font(.system(size: 11, weight: .semibold)).foregroundStyle(accent)
        }
    }

    private func joins(_ key: String) -> some View {
        let full = key == "FULL OUTER JOIN"
        return VStack(spacing: 4) {
            HStack {
                Text("左  1  2").foregroundStyle(accent)
                Spacer()
                Text("右  2  3").foregroundStyle(.white)
            }.font(.system(size: 11, weight: .semibold, design: .monospaced))
            Divider().overlay(.white.opacity(0.25))
            if key == "CROSS JOIN" {
                cells(["(1,2)", "(1,3)"], color: accent)
                cells(["(2,2)", "(2,3)"], color: accent)
            } else {
                VStack(spacing: 3) {
                    if full || key == "LEFT JOIN" { pair("1", "NULL") }
                    pair("2", "2")
                    if full || key == "RIGHT JOIN" { pair("NULL", "3") }
                }.frame(height: 66)
            }
        }.padding(.horizontal, 6)
    }

    private func pair(_ a: String, _ b: String) -> some View {
        HStack(spacing: 0) {
            Text(a).foregroundStyle(a == "NULL" ? .orange : accent).frame(maxWidth: .infinity)
            Text(a == b ? "=" : "┊").foregroundStyle(muted)
            Text(b).foregroundStyle(b == "NULL" ? .orange : .white).frame(maxWidth: .infinity)
        }.font(.system(size: 11, weight: .semibold, design: .monospaced))
            .frame(height: 20).background(accent.opacity(a == b ? 0.2 : 0.07), in: RoundedRectangle(cornerRadius: 5))
    }

    private var counting: some View {
        VStack(spacing: 6) {
            cells(["8", "NULL", "8"], color: muted)
            ForEach(["所有行    3", "非空值    2", "去重非空  1"], id: \.self) { text in
                Text(text).font(.system(size: 11, weight: .semibold, design: .monospaced)).foregroundStyle(accent)
            }
        }
    }
}

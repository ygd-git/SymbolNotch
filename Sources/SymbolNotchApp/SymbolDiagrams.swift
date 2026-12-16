import SwiftUI
import SymbolNotchCore

struct SymbolDiagramView: View {
    let hit: SymbolHit

    private var accent: Color {
        Color(hex: hit.entry.accentHex)
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.08, green: 0.09, blue: 0.13),
                            Color(red: 0.05, green: 0.06, blue: 0.09)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(accent.opacity(0.24), lineWidth: 1)
                )

            // Subtle micro-grid background
            Canvas { context, size in
                let step: CGFloat = 14
                var grid = Path()
                var x = step
                while x < size.width {
                    grid.move(to: CGPoint(x: x, y: 0))
                    grid.addLine(to: CGPoint(x: x, y: size.height))
                    x += step
                }
                var y = step
                while y < size.height {
                    grid.move(to: CGPoint(x: 0, y: y))
                    grid.addLine(to: CGPoint(x: size.width, y: y))
                    y += step
                }
                context.stroke(grid, with: .color(.white.opacity(0.035)), lineWidth: 0.6)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            diagramCanvas
                .padding(8)
        }
        .frame(width: 154, height: 116)
    }

    @ViewBuilder
    private var diagramCanvas: some View {
        switch hit.entry.diagram {
        case .belongs, .containsElement:
            belongsDiagram
        case .notBelongs, .notContainsElement:
            notBelongsDiagram
        case .properSubset:
            subsetDiagram(strict: true)
        case .subset:
            subsetDiagram(strict: false)
        case .properSuperset:
            subsetDiagram(strict: true, reversed: true)
        case .superset:
            subsetDiagram(strict: false, reversed: true)
        case .union:
            unionDiagram
        case .intersection:
            intersectionDiagram
        case .emptySet:
            emptySetDiagram
        case .forAll:
            quantifierDiagram(allMatched: true)
        case .exists:
            quantifierDiagram(allMatched: false)
        case .logicalAnd:
            truthTable(caption: "两者都真才为真", operation: { $0 && $1 })
        case .logicalOr:
            truthTable(caption: "至少一个为真", operation: { $0 || $1 })
        case .logicalNot:
            truthTable(caption: "真假互换", unary: true, operation: { a, _ in !a })
        case .implies:
            arrowDiagram(doubleLine: true, bidirectional: false, footer: "前者成立则后者成立")
        case .mapsTo:
            arrowDiagram(doubleLine: false, bidirectional: false, footer: "状态流转 / 映射")
        case .iff:
            arrowDiagram(doubleLine: true, bidirectional: true, footer: "双向互推 · 完全等价")
        case .notEqual:
            comparisonAxisDiagram(mode: .notEqual)
        case .lessOrEqual:
            comparisonAxisDiagram(mode: .lessOrEqual)
        case .greaterOrEqual:
            comparisonAxisDiagram(mode: .greaterOrEqual)
        case .approx:
            approxDiagram
        case .sum:
            sumDiagram
        case .closedInterval:
            intervalDiagram(leftLabel: "a", rightLabel: "b", leftClosed: true, rightClosed: true)
        case .openInterval:
            intervalDiagram(leftLabel: "a", rightLabel: "b", leftClosed: false, rightClosed: false)
        case .halfOpenInterval:
            intervalDiagram(leftLabel: "a", rightLabel: "b", leftClosed: true, rightClosed: false)
        case .dynamicInterval:
            let meta = hit.intervalMeta
            intervalDiagram(
                leftLabel: meta?.leftValue ?? "a",
                rightLabel: meta?.rightValue ?? "b",
                leftClosed: meta?.leftClosed ?? true,
                rightClosed: meta?.rightClosed ?? false
            )
        case .sql:
            SQLDiagram(entry: hit.entry, accent: accent)
        case .customBadge:
            customBadgeDiagram
        }
    }

    // MARK: - Set Theory Diagrams

    private var belongsDiagram: some View {
        Canvas { ctx, size in
            let center = CGPoint(x: size.width * 0.54, y: size.height * 0.44)
            let radius: CGFloat = 33
            let setCircle = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))

            ctx.fill(setCircle, with: .color(accent.opacity(0.18)))
            ctx.stroke(setCircle, with: .color(accent.opacity(0.85)), lineWidth: 1.8)

            // Element x inside the circle
            let pt = CGPoint(x: center.x - 6, y: center.y + 3)
            let halo = Path(ellipseIn: CGRect(x: pt.x - 11, y: pt.y - 11, width: 22, height: 22))
            ctx.fill(halo, with: .color(accent.opacity(0.28)))
            let dot = Path(ellipseIn: CGRect(x: pt.x - 5, y: pt.y - 5, width: 10, height: 10))
            ctx.fill(dot, with: .color(.white))
            ctx.stroke(dot, with: .color(accent), lineWidth: 2)

            drawText(ctx, "x", at: CGPoint(x: pt.x + 12, y: pt.y - 2), size: 11, weight: .bold, color: .white)
            drawText(ctx, "A", at: CGPoint(x: center.x + radius + 8, y: center.y - 20), size: 11, weight: .semibold, color: accent)
            drawText(ctx, hit.entry.diagram == .containsElement ? "集合 A 含有元素 x" : "元素 x 属于集合 A", at: CGPoint(x: size.width / 2, y: size.height - 9), size: 9.5, weight: .medium, color: .white.opacity(0.68))
        }
    }

    private var notBelongsDiagram: some View {
        Canvas { ctx, size in
            let center = CGPoint(x: size.width * 0.62, y: size.height * 0.44)
            let radius: CGFloat = 29
            let setCircle = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
            ctx.fill(setCircle, with: .color(.white.opacity(0.06)))
            ctx.stroke(setCircle, with: .color(.white.opacity(0.38)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))

            // Outside point
            let pt = CGPoint(x: size.width * 0.21, y: size.height * 0.44)
            let halo = Path(ellipseIn: CGRect(x: pt.x - 10, y: pt.y - 10, width: 20, height: 20))
            ctx.fill(halo, with: .color(accent.opacity(0.28)))
            let dot = Path(ellipseIn: CGRect(x: pt.x - 5, y: pt.y - 5, width: 10, height: 10))
            ctx.fill(dot, with: .color(accent))

            // Barrier slash
            var barrier = Path()
            barrier.move(to: CGPoint(x: size.width * 0.36, y: center.y - 12))
            barrier.addLine(to: CGPoint(x: size.width * 0.31, y: center.y + 12))
            ctx.stroke(barrier, with: .color(accent.opacity(0.9)), lineWidth: 2)

            drawText(ctx, "x", at: CGPoint(x: pt.x, y: pt.y - 18), size: 11, weight: .bold, color: accent)
            drawText(ctx, "A", at: CGPoint(x: center.x, y: center.y), size: 12, weight: .semibold, color: .white.opacity(0.55))
            drawText(ctx, hit.entry.diagram == .notContainsElement ? "集合 A 不含元素 x" : "元素 x 不属于集合 A", at: CGPoint(x: size.width / 2, y: size.height - 9), size: 9.5, weight: .medium, color: .white.opacity(0.68))
        }
    }

    private func subsetDiagram(strict: Bool, reversed: Bool = false) -> some View {
        Canvas { ctx, size in
            let outerCenter = CGPoint(x: size.width * 0.52, y: size.height * 0.44)
            let outerR: CGFloat = 34
            let outer = Path(ellipseIn: CGRect(x: outerCenter.x - outerR, y: outerCenter.y - outerR, width: outerR * 2, height: outerR * 2))
            ctx.fill(outer, with: .color(accent.opacity(0.11)))
            ctx.stroke(outer, with: .color(accent.opacity(0.65)), lineWidth: 1.5)

            let innerR: CGFloat = strict ? 18 : 24
            let innerCenter = CGPoint(x: strict ? outerCenter.x - 7 : outerCenter.x, y: strict ? outerCenter.y + 4 : outerCenter.y)
            let inner = Path(ellipseIn: CGRect(x: innerCenter.x - innerR, y: innerCenter.y - innerR, width: innerR * 2, height: innerR * 2))
            ctx.fill(inner, with: .color(accent.opacity(0.35)))
            ctx.stroke(inner, with: .color(accent), style: strict ? StrokeStyle(lineWidth: 1.8) : StrokeStyle(lineWidth: 1.8, dash: [5, 2]))

            if strict {
                // Extra element in the outer set only
                let extraPt = CGPoint(x: outerCenter.x + 19, y: outerCenter.y - 12)
                ctx.fill(Path(ellipseIn: CGRect(x: extraPt.x - 3, y: extraPt.y - 3, width: 6, height: 6)), with: .color(.white.opacity(0.75)))
            }

            drawText(ctx, reversed ? "B" : "A", at: innerCenter, size: 12, weight: .bold, color: .white)
            drawText(ctx, reversed ? "A" : "B", at: CGPoint(x: outerCenter.x + outerR + 9, y: outerCenter.y - 18), size: 11, weight: .semibold, color: accent)
            let caption = reversed
                ? (strict ? "A 真包含 B" : "A 包含 B（可相等）")
                : (strict ? "A 真包含于 B" : "A 包含于 B（可相等）")
            drawText(ctx, caption, at: CGPoint(x: size.width / 2, y: size.height - 9), size: 9.5, weight: .medium, color: .white.opacity(0.68))
        }
    }

    private var unionDiagram: some View {
        Canvas { ctx, size in
            let cy = size.height * 0.43
            let r: CGFloat = 29
            let c1 = CGPoint(x: size.width * 0.37, y: cy)
            let c2 = CGPoint(x: size.width * 0.63, y: cy)
            let leftCircle = Path(ellipseIn: CGRect(x: c1.x - r, y: c1.y - r, width: r * 2, height: r * 2))
            let rightCircle = Path(ellipseIn: CGRect(x: c2.x - r, y: c2.y - r, width: r * 2, height: r * 2))

            let fillGrad = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [accent.opacity(0.55), Color(hex: "#3B82F6").opacity(0.45)]),
                startPoint: CGPoint(x: c1.x - r, y: cy - r),
                endPoint: CGPoint(x: c2.x + r, y: cy + r)
            )
            ctx.fill(leftCircle, with: fillGrad)
            ctx.fill(rightCircle, with: fillGrad)
            ctx.stroke(leftCircle, with: .color(accent), lineWidth: 1.8)
            ctx.stroke(rightCircle, with: .color(accent), lineWidth: 1.8)

            drawText(ctx, "A", at: CGPoint(x: c1.x - 10, y: cy), size: 12, weight: .bold, color: .white)
            drawText(ctx, "B", at: CGPoint(x: c2.x + 10, y: cy), size: 12, weight: .bold, color: .white)
            drawText(ctx, "A 或 B 全都算", at: CGPoint(x: size.width / 2, y: size.height - 9), size: 9.5, weight: .medium, color: .white.opacity(0.75))
        }
    }

    private var intersectionDiagram: some View {
        Canvas { ctx, size in
            let cy = size.height * 0.43
            let r: CGFloat = 29
            let c1 = CGPoint(x: size.width * 0.37, y: cy)
            let c2 = CGPoint(x: size.width * 0.63, y: cy)
            let leftCircle = Path(ellipseIn: CGRect(x: c1.x - r, y: c1.y - r, width: r * 2, height: r * 2))
            let rightCircle = Path(ellipseIn: CGRect(x: c2.x - r, y: c2.y - r, width: r * 2, height: r * 2))

            ctx.fill(leftCircle, with: .color(.white.opacity(0.06)))
            ctx.fill(rightCircle, with: .color(.white.opacity(0.06)))

            // Clip to the lens intersection of leftCircle & rightCircle
            ctx.drawLayer { layerCtx in
                layerCtx.clip(to: leftCircle)
                layerCtx.fill(
                    rightCircle,
                    with: .linearGradient(
                        Gradient(colors: [accent.opacity(0.95), Color(hex: "#38BDF8").opacity(0.85)]),
                        startPoint: CGPoint(x: size.width / 2, y: cy - r),
                        endPoint: CGPoint(x: size.width / 2, y: cy + r)
                    )
                )
            }

            ctx.stroke(leftCircle, with: .color(.white.opacity(0.42)), lineWidth: 1.5)
            ctx.stroke(rightCircle, with: .color(.white.opacity(0.42)), lineWidth: 1.5)

            drawText(ctx, "A", at: CGPoint(x: c1.x - 12, y: cy), size: 11, weight: .semibold, color: .white.opacity(0.6))
            drawText(ctx, "B", at: CGPoint(x: c2.x + 12, y: cy), size: 11, weight: .semibold, color: .white.opacity(0.6))
            drawText(ctx, "只取公共重叠部分", at: CGPoint(x: size.width / 2, y: size.height - 9), size: 9.5, weight: .medium, color: .white.opacity(0.75))
        }
    }

    private var emptySetDiagram: some View {
        Canvas { ctx, size in
            let center = CGPoint(x: size.width / 2, y: size.height * 0.43)
            let r: CGFloat = 28
            let circle = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            ctx.fill(circle, with: .color(.white.opacity(0.04)))
            ctx.stroke(circle, with: .color(accent.opacity(0.85)), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))

            var slash = Path()
            slash.move(to: CGPoint(x: center.x - r + 4, y: center.y + r - 4))
            slash.addLine(to: CGPoint(x: center.x + r - 4, y: center.y - r + 4))
            ctx.stroke(slash, with: .color(accent), lineWidth: 2.2)

            drawText(ctx, "0 个元素 · 空集合", at: CGPoint(x: size.width / 2, y: size.height - 9), size: 9.5, weight: .medium, color: .white.opacity(0.72))
        }
    }

    // MARK: - Quantifier Diagrams

    private func quantifierDiagram(allMatched: Bool) -> some View {
        Canvas { ctx, size in
            let count = 5
            let boxW: CGFloat = 20
            let boxH: CGFloat = 28
            let gap: CGFloat = 5
            let totalW = CGFloat(count) * boxW + CGFloat(count - 1) * gap
            let startX = (size.width - totalW) / 2
            let y = size.height * 0.30

            for i in 0..<count {
                let active = allMatched || i == 2
                let rect = CGRect(x: startX + CGFloat(i) * (boxW + gap), y: y, width: boxW, height: boxH)
                let box = Path(roundedRect: rect, cornerRadius: 6)

                if active {
                    if !allMatched {
                        let glow = Path(roundedRect: rect.insetBy(dx: -3, dy: -3), cornerRadius: 8)
                        ctx.fill(glow, with: .color(accent.opacity(0.28)))
                    }
                    ctx.fill(box, with: .color(accent.opacity(0.85)))
                    ctx.stroke(box, with: .color(.white.opacity(0.45)), lineWidth: 1)

                    // Checkmark
                    var check = Path()
                    check.move(to: CGPoint(x: rect.minX + 5.5, y: rect.midY + 0.5))
                    check.addLine(to: CGPoint(x: rect.minX + 9, y: rect.midY + 4))
                    check.addLine(to: CGPoint(x: rect.maxX - 5, y: rect.midY - 4.5))
                    ctx.stroke(check, with: .color(Color(red: 0.04, green: 0.14, blue: 0.1)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                } else {
                    ctx.fill(box, with: .color(.white.opacity(0.08)))
                    ctx.stroke(box, with: .color(.white.opacity(0.22)), lineWidth: 1)
                }
            }

            let badge = allMatched ? "ALL ✓ (5/5 全满足)" : "ANY ✓ (至少 1 个)"
            drawText(ctx, badge, at: CGPoint(x: size.width / 2, y: size.height - 14), size: 9.5, weight: .semibold, color: accent)
        }
    }

    // MARK: - Logic & Flow Diagrams

    private func truthTable(
        caption: String, unary: Bool = false, operation: @escaping (Bool, Bool) -> Bool
    ) -> some View {
        Canvas { ctx, size in
            let columns: [CGFloat] = unary ? [44, 94] : [27, 64, 109]
            let headings = unary ? ["A", "结果"] : ["A", "B", "结果"]
            for (x, heading) in zip(columns, headings) {
                drawText(ctx, heading, at: CGPoint(x: x, y: 9), size: 10, weight: .bold, color: .white)
            }
            let count = unary ? 2 : 4
            let step = CGFloat(64) / CGFloat(count)
            for row in 0..<count {
                let a = row < count / 2
                let b = row.isMultiple(of: 2)
                let result = operation(a, b)
                let values = unary ? [a, result] : [a, b, result]
                let y = 17 + (CGFloat(row) + 0.5) * step
                for (index, x) in columns.enumerated() {
                    let output = index == columns.count - 1
                    let active = values[index]
                    let rect = CGRect(x: x - 14, y: y - 7, width: 28, height: 14)
                    let box = Path(roundedRect: rect, cornerRadius: 4)
                    let tint = output ? accent : Color.white
                    ctx.fill(box, with: .color(tint.opacity(active ? (output ? 0.32 : 0.12) : 0.04)))
                    if output && active { ctx.stroke(box, with: .color(accent), lineWidth: 1) }
                    drawText(ctx, active ? "真" : "假", at: CGPoint(x: x, y: y), size: 10,
                             weight: .semibold, color: active ? tint : .white.opacity(0.55))
                }
            }
            drawText(ctx, caption, at: CGPoint(x: size.width / 2, y: size.height - 8),
                     size: 9.5, weight: .medium, color: .white.opacity(0.75))
        }
    }

    private func arrowDiagram(doubleLine: Bool, bidirectional: Bool, footer: String) -> some View {
        Canvas { ctx, size in
            let cy = size.height * 0.42
            let leftRect = CGRect(x: 10, y: cy - 16, width: 32, height: 32)
            let rightRect = CGRect(x: size.width - 42, y: cy - 16, width: 32, height: 32)

            let leftBox = Path(roundedRect: leftRect, cornerRadius: 9)
            let rightBox = Path(roundedRect: rightRect, cornerRadius: 9)

            ctx.fill(leftBox, with: .color(accent.opacity(0.26)))
            ctx.stroke(leftBox, with: .color(accent), lineWidth: 1.6)
            ctx.fill(rightBox, with: .color(accent.opacity(bidirectional ? 0.26 : 0.18)))
            ctx.stroke(rightBox, with: .color(accent.opacity(bidirectional ? 1.0 : 0.8)), lineWidth: 1.6)

            drawText(ctx, "A", at: CGPoint(x: leftRect.midX, y: leftRect.midY), size: 13, weight: .bold, color: .white)
            drawText(ctx, "B", at: CGPoint(x: rightRect.midX, y: rightRect.midY), size: 13, weight: .bold, color: .white)

            let startX = leftRect.maxX + 6
            let endX = rightRect.minX - 6

            var shafts = Path()
            if doubleLine {
                shafts.move(to: CGPoint(x: startX + (bidirectional ? 5 : 0), y: cy - 3.2))
                shafts.addLine(to: CGPoint(x: endX - 5, y: cy - 3.2))
                shafts.move(to: CGPoint(x: startX + (bidirectional ? 5 : 0), y: cy + 3.2))
                shafts.addLine(to: CGPoint(x: endX - 5, y: cy + 3.2))
            } else {
                shafts.move(to: CGPoint(x: startX, y: cy))
                shafts.addLine(to: CGPoint(x: endX - 4, y: cy))
            }
            ctx.stroke(shafts, with: .color(accent), style: StrokeStyle(lineWidth: 2, lineCap: .round))

            // Right arrowhead
            var rightHead = Path()
            rightHead.move(to: CGPoint(x: endX - 8, y: cy - 7))
            rightHead.addLine(to: CGPoint(x: endX, y: cy))
            rightHead.addLine(to: CGPoint(x: endX - 8, y: cy + 7))
            ctx.stroke(rightHead, with: .color(accent), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))

            // Left arrowhead for iff
            if bidirectional {
                var leftHead = Path()
                leftHead.move(to: CGPoint(x: startX + 8, y: cy - 7))
                leftHead.addLine(to: CGPoint(x: startX, y: cy))
                leftHead.addLine(to: CGPoint(x: startX + 8, y: cy + 7))
                ctx.stroke(leftHead, with: .color(accent), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
            }

            drawText(ctx, footer, at: CGPoint(x: size.width / 2, y: size.height - 9), size: 9.5, weight: .medium, color: .white.opacity(0.75))
        }
    }

    // MARK: - Comparison & Approximation Diagrams

    private enum ComparisonMode { case notEqual, lessOrEqual, greaterOrEqual }

    private func comparisonAxisDiagram(mode: ComparisonMode) -> some View {
        Canvas { ctx, size in
            let cy = size.height * 0.46
            let leftX: CGFloat = 12
            let rightX = size.width - 12
            let midX = size.width / 2

            // Base number line
            var baseLine = Path()
            baseLine.move(to: CGPoint(x: leftX, y: cy))
            baseLine.addLine(to: CGPoint(x: rightX, y: cy))
            ctx.stroke(baseLine, with: .color(.white.opacity(0.24)), style: StrokeStyle(lineWidth: 2, lineCap: .round))

            // Highlighted range
            var active = Path()
            switch mode {
            case .notEqual:
                active.move(to: CGPoint(x: leftX, y: cy))
                active.addLine(to: CGPoint(x: midX - 7, y: cy))
                active.move(to: CGPoint(x: midX + 7, y: cy))
                active.addLine(to: CGPoint(x: rightX, y: cy))
            case .lessOrEqual:
                active.move(to: CGPoint(x: leftX, y: cy))
                active.addLine(to: CGPoint(x: midX, y: cy))
            case .greaterOrEqual:
                active.move(to: CGPoint(x: midX, y: cy))
                active.addLine(to: CGPoint(x: rightX, y: cy))
            }
            ctx.stroke(active, with: .color(accent), style: StrokeStyle(lineWidth: 4, lineCap: .round))

            // Endpoint dot
            let dotRect = CGRect(x: midX - 6, y: cy - 6, width: 12, height: 12)
            let dotPath = Path(ellipseIn: dotRect)
            if mode == .notEqual {
                ctx.fill(dotPath, with: .color(Color(red: 0.06, green: 0.07, blue: 0.1)))
                ctx.stroke(dotPath, with: .color(accent), lineWidth: 2.2)
                drawText(ctx, "排除此值", at: CGPoint(x: midX, y: cy - 19), size: 9.5, weight: .semibold, color: accent)
            } else {
                ctx.fill(dotPath, with: .color(accent))
                ctx.stroke(dotPath, with: .color(.white), lineWidth: 1.5)
                drawText(ctx, "含边界 ●", at: CGPoint(x: midX, y: cy - 19), size: 9.5, weight: .semibold, color: accent)
            }

            let caption: String = {
                switch mode {
                case .notEqual: return "两边都行，唯独不能等于"
                case .lessOrEqual: return "向左延伸 · 不超过上限"
                case .greaterOrEqual: return "向右延伸 · 不低于下限"
                }
            }()
            drawText(ctx, caption, at: CGPoint(x: size.width / 2, y: size.height - 10), size: 9.2, weight: .medium, color: .white.opacity(0.72))
        }
    }

    private var approxDiagram: some View {
        Canvas { ctx, size in
            let cy = size.height * 0.44
            let leftX: CGFloat = 14
            let rightX = size.width - 14

            var refLine = Path()
            refLine.move(to: CGPoint(x: leftX, y: cy))
            refLine.addLine(to: CGPoint(x: rightX, y: cy))
            ctx.stroke(refLine, with: .color(.white.opacity(0.32)), style: StrokeStyle(lineWidth: 1.4, dash: [4, 3]))

            var wave = Path()
            let steps = 40
            for i in 0...steps {
                let t = CGFloat(i) / CGFloat(steps)
                let x = leftX + (rightX - leftX) * t
                let y = cy + sin(t * .pi * 4) * 6.5
                if i == 0 {
                    wave.move(to: CGPoint(x: x, y: y))
                } else {
                    wave.addLine(to: CGPoint(x: x, y: y))
                }
            }
            ctx.stroke(wave, with: .color(accent), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))

            drawText(ctx, "目标值上下浮动", at: CGPoint(x: size.width / 2, y: size.height - 10), size: 9.5, weight: .medium, color: .white.opacity(0.75))
        }
    }

    // MARK: - Aggregate & Dynamic Interval Diagrams

    private var sumDiagram: some View {
        Canvas { ctx, size in
            let baseY = size.height * 0.72
            let heights: [CGFloat] = [14, 22, 18, 28]
            let barW: CGFloat = 12
            let gap: CGFloat = 5
            let startX: CGFloat = 14

            for (idx, h) in heights.enumerated() {
                let x = startX + CGFloat(idx) * (barW + gap)
                let rect = CGRect(x: x, y: baseY - h, width: barW, height: h)
                ctx.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(accent.opacity(0.42 + Double(idx) * 0.1)))
            }

            // Plus arrow to total bar
            let arrowX: CGFloat = startX + 4 * (barW + gap) + 4
            drawText(ctx, "→", at: CGPoint(x: arrowX + 4, y: baseY - 20), size: 13, weight: .bold, color: .white.opacity(0.6))

            let totalRect = CGRect(x: size.width - 36, y: baseY - 52, width: 22, height: 52)
            ctx.fill(
                Path(roundedRect: totalRect, cornerRadius: 5),
                with: .linearGradient(
                    Gradient(colors: [accent, Color(hex: "#6366F1")]),
                    startPoint: CGPoint(x: totalRect.midX, y: totalRect.minY),
                    endPoint: CGPoint(x: totalRect.midX, y: totalRect.maxY)
                )
            )
            drawText(ctx, hit.entry.isCustom ? "合计" : "Σ", at: CGPoint(x: totalRect.midX, y: totalRect.minY - 10), size: 12, weight: .bold, color: accent)
            drawText(ctx, "多项汇总 = SUM", at: CGPoint(x: size.width / 2, y: size.height - 9), size: 9.5, weight: .medium, color: .white.opacity(0.75))
        }
    }

    private func intervalDiagram(
        leftLabel: String,
        rightLabel: String,
        leftClosed: Bool,
        rightClosed: Bool
    ) -> some View {
        Canvas { ctx, size in
            let cy = size.height * 0.48
            let axisLeft: CGFloat = 10
            let axisRight = size.width - 10
            let p1 = size.width * 0.25
            let p2 = size.width * 0.75

            // Full number axis
            var axis = Path()
            axis.move(to: CGPoint(x: axisLeft, y: cy))
            axis.addLine(to: CGPoint(x: axisRight, y: cy))
            ctx.stroke(axis, with: .color(.white.opacity(0.2)), style: StrokeStyle(lineWidth: 2, lineCap: .round))

            // Highlighted interval segment + glow
            var glowSeg = Path()
            glowSeg.move(to: CGPoint(x: p1, y: cy))
            glowSeg.addLine(to: CGPoint(x: p2, y: cy))
            ctx.stroke(glowSeg, with: .color(accent.opacity(0.28)), style: StrokeStyle(lineWidth: 11, lineCap: .round))

            var seg = Path()
            seg.move(to: CGPoint(x: p1, y: cy))
            seg.addLine(to: CGPoint(x: p2, y: cy))
            ctx.stroke(seg, with: .color(accent), style: StrokeStyle(lineWidth: 4, lineCap: .round))

            // Left & right endpoints
            drawEndpoint(ctx, at: CGPoint(x: p1, y: cy), closed: leftClosed, tag: leftClosed ? "含 ●" : "不含 ○", label: leftLabel)
            drawEndpoint(ctx, at: CGPoint(x: p2, y: cy), closed: rightClosed, tag: rightClosed ? "含 ●" : "不含 ○", label: rightLabel)

            let footer = "\(leftClosed ? "[" : "(") 实心含 · 空心不含 \(rightClosed ? "]" : ")")"
            drawText(ctx, footer, at: CGPoint(x: size.width / 2, y: size.height - 8), size: 9, weight: .medium, color: .white.opacity(0.65))
        }
    }

    private func drawEndpoint(
        _ ctx: GraphicsContext,
        at point: CGPoint,
        closed: Bool,
        tag: String,
        label: String
    ) {
        let dot = Path(ellipseIn: CGRect(x: point.x - 6, y: point.y - 6, width: 12, height: 12))
        if closed {
            ctx.fill(dot, with: .color(accent))
            ctx.stroke(dot, with: .color(.white), lineWidth: 1.5)
        } else {
            ctx.fill(dot, with: .color(Color(red: 0.06, green: 0.07, blue: 0.1)))
            ctx.stroke(dot, with: .color(accent), lineWidth: 2.3)
        }

        drawText(ctx, tag, at: CGPoint(x: point.x, y: point.y - 19), size: 9, weight: .semibold, color: closed ? accent : .white.opacity(0.7))

        let displayLabel = label.count > 8 ? String(label.prefix(7)) + "…" : label
        let fontSize: CGFloat = displayLabel.count > 5 ? 9 : 10.5
        drawText(ctx, displayLabel, at: CGPoint(x: point.x, y: point.y + 18), size: fontSize, weight: .bold, color: .white)
    }

    private var customBadgeDiagram: some View {
        Canvas { ctx, size in
            let center = CGPoint(x: size.width / 2, y: size.height * 0.45)
            let outer = Path(ellipseIn: CGRect(x: center.x - 32, y: center.y - 32, width: 64, height: 64))
            ctx.fill(outer, with: .color(accent.opacity(0.16)))
            ctx.stroke(outer, with: .color(accent.opacity(0.75)), style: StrokeStyle(lineWidth: 1.6, dash: [5, 3]))
            let symbol = hit.displaySymbol
            let label = symbol.count > 6 ? String(symbol.prefix(5)) + "…" : symbol
            let fontSize = min(28, 54 / CGFloat(max(1, label.count)))
            drawText(ctx, label, at: center, size: fontSize, weight: .bold, color: .white)
            drawText(ctx, "自定义词库", at: CGPoint(x: size.width / 2, y: size.height - 9), size: 9.5, weight: .medium, color: accent)
        }
    }

    private func drawText(
        _ ctx: GraphicsContext,
        _ string: String,
        at point: CGPoint,
        size: CGFloat,
        weight: Font.Weight,
        color: Color
    ) {
        let resolved = ctx.resolve(
            Text(string)
                .font(.system(size: size, weight: weight, design: .rounded))
                .foregroundStyle(color)
        )
        ctx.draw(resolved, at: point, anchor: .center)
    }
}

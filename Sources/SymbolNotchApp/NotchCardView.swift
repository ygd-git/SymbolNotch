import SwiftUI
import SymbolNotchCore

/// Classic MacBook Dynamic Island / Notch silhouette with subtle top concave wings and rounded bottom corners.
struct NotchWingShape: Shape {
    var topWingRadius: CGFloat = 14
    var bottomCornerRadius: CGFloat = 24

    func path(in rect: CGRect) -> Path {
        let tw = min(topWingRadius, rect.width / 6)
        let br = min(bottomCornerRadius, (rect.width - tw * 2) / 2, rect.height / 2)

        var path = Path()
        // Start at top-left outer wing tip
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        // Concave curve inward into the left vertical edge
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + tw, y: rect.minY + tw),
            control: CGPoint(x: rect.minX + tw, y: rect.minY)
        )
        // Left side downward
        path.addLine(to: CGPoint(x: rect.minX + tw, y: rect.maxY - br))
        // Bottom-left rounded corner
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + tw + br, y: rect.maxY),
            control: CGPoint(x: rect.minX + tw, y: rect.maxY)
        )
        // Bottom edge
        path.addLine(to: CGPoint(x: rect.maxX - tw - br, y: rect.maxY))
        // Bottom-right rounded corner
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - tw, y: rect.maxY - br),
            control: CGPoint(x: rect.maxX - tw, y: rect.maxY)
        )
        // Right side upward
        path.addLine(to: CGPoint(x: rect.maxX - tw, y: rect.minY + tw))
        // Concave curve outward to top-right wing tip
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY),
            control: CGPoint(x: rect.maxX - tw, y: rect.minY)
        )
        path.closeSubpath()
        return path
    }
}

@MainActor
final class NotchViewModel: ObservableObject {
    var slides: [EggPresentation] = []
    var egg: EggPresentation? { slides.indices.contains(selectedIndex) ? slides[selectedIndex] : nil }
    @Published var matchResult: MatchResult?
    @Published var selectedIndex: Int = 0
    @Published var isHovering: Bool = false
    @Published var progress: Double = 1.0
    @Published var topContentInset: CGFloat = 10
    @Published var scale: CGFloat = 1
    @Published var largeText = false

    var currentHit: SymbolHit? {
        guard let hits = matchResult?.hits, !hits.isEmpty else { return nil }
        let safeIndex = min(max(0, selectedIndex), hits.count - 1)
        return hits[safeIndex]
    }
}

struct NotchCardView: View {
    @ObservedObject var viewModel: NotchViewModel
    let onDismiss: () -> Void
    let onSelectHit: (Int) -> Void

    var body: some View {
        Group {
            if let egg = viewModel.egg {
                GeometryReader { area in
                    EggIsland(egg: egg, model: viewModel, close: onDismiss, select: onSelectHit)
                        .frame(width: area.size.width / viewModel.scale, height: area.size.height / viewModel.scale)
                        .scaleEffect(viewModel.scale, anchor: .topLeading)
                }
            } else if let result = viewModel.matchResult, let hit = viewModel.currentHit {
                GeometryReader { area in
                    cardBody(result: result, hit: hit)
                        .frame(width: area.size.width / viewModel.scale, height: area.size.height / viewModel.scale, alignment: .top)
                        .scaleEffect(viewModel.scale, anchor: .topLeading)
                }
            } else {
                Color.clear
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func cardBody(result: MatchResult, hit: SymbolHit) -> some View {
        let accent = Color(hex: hit.entry.accentHex)

        return VStack(alignment: .leading, spacing: 0) {
            // Top safe area spacing (clears physical MacBook notch when present)
            Spacer()
                .frame(height: viewModel.topContentInset)

            VStack(alignment: .leading, spacing: 9) {
                // Formula context header (when triggered by a short expression or multi-symbol clip)
                if result.isFormula || result.hits.count > 1 {
                    formulaHeader(result: result, accent: accent)
                }

                // Main content: left vector diagram + right explanation & code example
                HStack(alignment: .center, spacing: 14) {
                    SymbolDiagramView(hit: hit)

                    VStack(alignment: .leading, spacing: 6) {
                        // Title row
                        HStack(alignment: .center, spacing: 8) {
                            Text(hit.displaySymbol)
                                .lineLimit(1).minimumScaleFactor(0.75)
                                .font(.system(size: hit.displaySymbol.count > 4 ? 12.5 : (hit.displaySymbol.count > 2 ? 14 : 18), weight: .bold, design: .rounded))
                                .foregroundStyle(accent)
                                .frame(maxWidth: hit.displaySymbol.count > 10 ? 133 : nil)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(
                                    Capsule()
                                        .fill(accent.opacity(0.16))
                                        .overlay(Capsule().strokeBorder(accent.opacity(0.35), lineWidth: 0.8))
                                )

                            VStack(alignment: .leading, spacing: 1) {
                                Text(hit.displayName)
                                    .font(.system(size: viewModel.largeText ? 18 : 15, weight: .bold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)

                                Text(hit.entry.reading)
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.56))
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 4)

                            Button(action: onDismiss) {
                                Image(systemName: "xmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white.opacity(0.55))
                                    .frame(width: 22, height: 22)
                                    .background(Circle().fill(.white.opacity(0.09)))
                            }
                            .buttonStyle(.plain)
                            .help("收起提示")
                        }

                        // Plain Chinese explanation
                        Text(hit.displayMeaning)
                            .font(.system(size: viewModel.largeText ? 15 : 12.5, weight: .regular))
                            .foregroundStyle(.white.opacity(0.92))
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                            .lineLimit(2)

                        // Code / SQL example block
                        HStack(alignment: .center, spacing: 7) {
                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(accent)
                                .frame(width: 2.5, height: 14)

                            Text(hit.displayCodeExample.isEmpty ? hit.displaySymbol + "   ·   " + hit.displayName : hit.displayCodeExample)
                                .font(.system(size: viewModel.largeText ? 13 : 11, weight: .medium, design: .monospaced))
                                .foregroundStyle(Color(red: 0.86, green: 0.93, blue: 1.0))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .truncationMode(.tail)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(.white.opacity(0.065))
                        )

                        // Concrete business example
                        Text(hit.entry.businessExample.isEmpty ? hit.entry.category.rawValue : "例：\(hit.entry.businessExample)")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.white.opacity(0.58))
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                // Bottom countdown bar
                HStack(spacing: 8) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(.white.opacity(0.1))
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [accent.opacity(0.95), accent.opacity(0.55)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: max(0, geo.size.width * viewModel.progress))
                                .animation(.linear(duration: 0.06), value: viewModel.progress)
                        }
                    }
                    .frame(height: 2.5)

                    if viewModel.isHovering {
                        Text("悬停中")
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(accent.opacity(0.9))
                    }
                }
            }
            .padding(.horizontal, 30)
            .padding(.top, 6)
            .padding(.bottom, 12)
        }
        .background(
            NotchWingShape(topWingRadius: 14, bottomCornerRadius: 24)
                .fill(Color(red: 0.035, green: 0.038, blue: 0.052))
                .overlay(
                    NotchWingShape(topWingRadius: 14, bottomCornerRadius: 24)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    .white.opacity(0.04),
                                    .white.opacity(0.15),
                                    accent.opacity(0.28)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 0.9
                        )
                )
                .shadow(color: .black.opacity(0.52), radius: 18, x: 0, y: 10)
        )
        .animation(.easeOut(duration: 0.16), value: viewModel.selectedIndex)
    }

    private func formulaHeader(result: MatchResult, accent: Color) -> some View {
        HStack(spacing: 8) {
            HStack(spacing: 5) {
                Text("公式")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1.5)
                    .background(Capsule().fill(.white.opacity(0.09)))

                Text(result.sourceText)
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 6)

            if result.hits.count > 1 {
                HStack(spacing: 4) {
                    ForEach(Array(result.hits.enumerated()), id: \.element.id) { idx, item in
                        let isSelected = idx == viewModel.selectedIndex
                        let itemAccent = Color(hex: item.entry.accentHex)
                        Button {
                            onSelectHit(idx)
                        } label: {
                            Text(item.displaySymbol)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(isSelected ? Color.black : .white.opacity(0.8))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(
                                    Capsule()
                                        .fill(isSelected ? itemAccent : .white.opacity(0.11))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(.white.opacity(0.055))
        )
    }
}

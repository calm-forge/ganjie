import SwiftUI

struct TrendPoint: Identifiable, Equatable {
    var id: String { "\(label)|\(fullLabel)|\(valueCents)" }
    let label: String
    let fullLabel: String
    let valueCents: Int64
}

struct DonutSegment: Identifiable, Equatable {
    var id: String { key }
    let key: String
    let name: String
    let valueCents: Int64
    let color: Color
}

struct TrendLineChart: View {
    @Environment(\.ganjieColors) private var c

    let points: [TrendPoint]
    let activeIndex: Int
    let onSelectIndex: (Int) -> Void

    var body: some View {
        if !points.isEmpty {
            VStack(spacing: 4) {
                GeometryReader { geo in
                    let width = geo.size.width
                    let height = geo.size.height

                    Canvas { context, size in
                        let padX: CGFloat = 12
                        let padTop: CGFloat = 14
                        let padBottom: CGFloat = 10
                        let chartW = max(1, size.width - padX * 2)
                        let chartH = max(1, size.height - padTop - padBottom)
                        let baseY = size.height - padBottom

                        let maxVal = max(Int64(10_000), points.map(\.valueCents).max() ?? 10_000)
                        let coords: [CGPoint] = points.enumerated().map { idx, p in
                            let x: CGFloat = points.count == 1
                                ? padX + chartW / 2
                                : padX + (CGFloat(idx) / CGFloat(points.count - 1)) * chartW
                            let ratio = CGFloat(p.valueCents) / CGFloat(maxVal)
                            let y = padTop + (1 - ratio) * chartH
                            return CGPoint(x: x, y: y)
                        }

                        // Baseline hairline
                        var baseLine = Path()
                        baseLine.move(to: CGPoint(x: padX, y: baseY))
                        baseLine.addLine(to: CGPoint(x: size.width - padX, y: baseY))
                        context.stroke(baseLine, with: .color(c.border), lineWidth: 1)

                        guard let first = coords.first, let last = coords.last else { return }

                        // Smooth cubic Bezier path
                        var linePath = Path()
                        linePath.move(to: first)
                        for i in 1..<coords.count {
                            let p0 = coords[i - 1]
                            let p1 = coords[i]
                            let cx = (p0.x + p1.x) / 2
                            linePath.addCurve(
                                to: p1,
                                control1: CGPoint(x: cx, y: p0.y),
                                control2: CGPoint(x: cx, y: p1.y)
                            )
                        }

                        var areaPath = linePath
                        areaPath.addLine(to: CGPoint(x: last.x, y: baseY))
                        areaPath.addLine(to: CGPoint(x: first.x, y: baseY))
                        areaPath.closeSubpath()

                        let gradient = Gradient(colors: [c.accent.opacity(0.22), Color.clear])
                        context.fill(
                            areaPath,
                            with: .linearGradient(
                                gradient,
                                startPoint: CGPoint(x: 0, y: padTop),
                                endPoint: CGPoint(x: 0, y: baseY)
                            )
                        )

                        context.stroke(
                            linePath,
                            with: .color(c.accent),
                            style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
                        )

                        let safeIdx = min(max(0, activeIndex), coords.count - 1)
                        for (idx, pt) in coords.enumerated() {
                            if idx == safeIdx {
                                let glowRect = CGRect(x: pt.x - 7, y: pt.y - 7, width: 14, height: 14)
                                context.fill(Path(ellipseIn: glowRect), with: .color(c.accent.opacity(0.22)))
                                let dotRect = CGRect(x: pt.x - 3.8, y: pt.y - 3.8, width: 7.6, height: 7.6)
                                context.fill(Path(ellipseIn: dotRect), with: .color(c.accent))
                            } else {
                                let dotRect = CGRect(x: pt.x - 2.5, y: pt.y - 2.5, width: 5, height: 5)
                                let circle = Path(ellipseIn: dotRect)
                                context.fill(circle, with: .color(c.surface))
                                context.stroke(circle, with: .color(c.accent), lineWidth: 1.5)
                            }
                        }
                    }
                    .frame(width: width, height: height)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onEnded { value in
                                selectIndex(at: value.location.x, totalWidth: width)
                            }
                    )
                }
                .frame(height: 104)

                // X-axis start / middle / end labels
                HStack {
                    Text(points.first?.label ?? "")
                        .font(.system(size: 11))
                        .foregroundColor(c.faint)
                    Spacer()
                    if points.count >= 3 {
                        Text(points[points.count / 2].label)
                            .font(.system(size: 11))
                            .foregroundColor(c.faint)
                        Spacer()
                    }
                    if points.count >= 2 {
                        Text(points.last?.label ?? "")
                            .font(.system(size: 11))
                            .foregroundColor(c.faint)
                    }
                }
                .padding(.horizontal, 6)
            }
        }
    }

    private func selectIndex(at x: CGFloat, totalWidth: CGFloat) {
        guard !points.isEmpty else { return }
        if points.count == 1 {
            onSelectIndex(0)
            return
        }
        let padX: CGFloat = 12
        let usableW = max(1, totalWidth - padX * 2)
        let step = usableW / CGFloat(points.count - 1)
        let raw = Int(((x - padX) / step).rounded())
        let clamped = min(max(0, raw), points.count - 1)
        onSelectIndex(clamped)
    }
}

struct DonutChart: View {
    @Environment(\.ganjieColors) private var c

    let segments: [DonutSegment]
    let selectedKey: String?
    let centerName: String
    let centerPercent: Int
    let onSelectKey: (String) -> Void

    var body: some View {
        let total = Double(max(Int64(1), segments.reduce(0) { $0 + $1.valueCents }))

        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            ZStack {
                Canvas { context, size in
                    let baseStroke: CGFloat = 11
                    let selStroke: CGFloat = 13.5
                    let inset = selStroke / 2 + 2
                    let radius = max(1, (min(size.width, size.height) - inset * 2) / 2)
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)

                    // Background track
                    var track = Path()
                    track.addArc(
                        center: center,
                        radius: radius,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360),
                        clockwise: false
                    )
                    context.stroke(track, with: .color(c.surface2), lineWidth: baseStroke)

                    let gapDeg: Double = segments.count > 1 ? 2.2 : 0.0
                    var startAngle: Double = -90.0

                    for seg in segments {
                        let rawSweep = (Double(seg.valueCents) / total) * 360.0
                        let sweep = max(1.2, rawSweep - gapDeg)
                        let isSelected = selectedKey == seg.key
                        let dimmed = selectedKey != nil && !isSelected

                        var arc = Path()
                        arc.addArc(
                            center: center,
                            radius: radius,
                            startAngle: .degrees(startAngle),
                            endAngle: .degrees(startAngle + sweep),
                            clockwise: false
                        )
                        context.stroke(
                            arc,
                            with: .color(seg.color.opacity(dimmed ? 0.25 : 1.0)),
                            style: StrokeStyle(lineWidth: isSelected ? selStroke : baseStroke, lineCap: .butt)
                        )
                        startAngle += rawSweep
                    }
                }
                .contentShape(Circle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onEnded { value in
                            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
                            let dx = value.location.x - center.x
                            let dy = value.location.y - center.y
                            let dist = hypot(dx, dy)
                            guard dist >= side * 0.22 else { return }

                            var angle = atan2(Double(dy), Double(dx)) * 180.0 / .pi + 90.0
                            if angle < 0 { angle += 360.0 }

                            var acc = 0.0
                            for seg in segments {
                                let sweep = (Double(seg.valueCents) / total) * 360.0
                                if angle >= acc && angle <= acc + sweep {
                                    onSelectKey(seg.key)
                                    return
                                }
                                acc += sweep
                            }
                        }
                )

                VStack(spacing: 1) {
                    Text(centerName)
                        .font(.system(size: 11))
                        .foregroundColor(c.faint)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Text("\(centerPercent)%")
                        .font(.system(size: 14, weight: .semibold))
                        .monospacedDigit()
                        .foregroundColor(c.ink)
                }
                .padding(.horizontal, 16)
                .allowsHitTesting(false)
            }
        }
    }
}

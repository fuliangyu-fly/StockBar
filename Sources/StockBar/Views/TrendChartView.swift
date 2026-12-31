import SwiftUI
import Charts

struct TrendChartView: View {
    let points: [TrendPoint]
    let prevClose: Double

    private let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    var body: some View {
        Group {
            if points.isEmpty {
                Text("暂无分时数据")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(height: 150)
            } else {
                VStack(spacing: 4) {
                    // 头部信息条：最新价 / 涨跌额 / 成交量（参考 go-stock / tickflow 看板顶部信息条）
                    headerInfoBar
                    // 分时主图：价格线 + 昨收零轴 + MA均价 + 末点标签
                    pricePane
                        .frame(height: 90)
                    // 成交量副图：柱 + 放量弱量染色
                    volumePane
                        .frame(height: 30)
                }
            }
        }
    }

    // MARK: 头部信息条

    private var headerInfoBar: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            if let last = points.last {
                let delta = last.price - prevClose
                let deltaPct = prevClose > 0 ? delta / prevClose * 100 : 0
                let color = changeColor(delta)
                Text(String(format: "%.3f", last.price))
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundStyle(color)
                Text(String(format: "%+.3f", delta))
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(color)
                Text(String(format: "%+.2f%%", deltaPct))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(color)
                Spacer()
                Text("昨收 \(String(format: "%.3f", prevClose))")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(.secondary)
                if !points.isEmpty {
                    let totalAmount = points.map(\.amount).reduce(0, +)
                    Text("成交 \(formatCompact(totalAmount))")
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.horizontal, 4)
    }

    // MARK: 价格主图

    private var pricePane: some View {
        let last = points.last
        let baseline = prevClose > 0 ? prevClose : (points.first?.price ?? 0)
        let ma5Points = movingAverage(points: points, window: 5)
        return Chart(points) { point in
            LineMark(
                x: .value("时间", point.time),
                y: .value("价格", point.price)
            )
            .foregroundStyle(priceColor)
            .lineStyle(StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))

            AreaMark(
                x: .value("时间", point.time),
                y: .value("价格", point.price)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [priceColor.opacity(0.22), priceColor.opacity(0.0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            // 昨收参考虚线（零轴）
            RuleMark(y: .value("昨收", baseline))
                .foregroundStyle(Color.secondary.opacity(0.55))
                .lineStyle(StrokeStyle(lineWidth: 0.7, dash: [3, 2]))

            if let last, point.id == last.id {
                // 末点标签（参考 tickflow 看板右下价格标签）
                PointMark(
                    x: .value("时间", point.time),
                    y: .value("价格", point.price)
                )
                .foregroundStyle(priceColor)
                .symbolSize(22)
                .annotation(position: .trailing, spacing: 2) {
                    Text(String(format: "%.2f%%", prevClose > 0 ? (last.price - prevClose) / prevClose * 100 : 0))
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                        .foregroundColor(.white)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(
                            RoundedRectangle(cornerRadius: 3).fill(priceColor)
                        )
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisValueLabel(format: .dateTime.hour().minute())
                    .font(.system(size: 9))
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                AxisValueLabel()
                    .font(.system(size: 9))
            }
        }
        .chartYScale(domain: yDomain)
        .overlay(alignment: .topLeading) {
            // MA 图例
            if !ma5Points.isEmpty {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.purple)
                        .frame(width: 6, height: 6)
                    Text("MA5 均价")
                        .font(.system(size: 8))
                        .foregroundColor(.secondary)
                }
                .padding(4)
                .background(Color.primary.opacity(0.04))
                .cornerRadius(4)
                .padding(4)
            }
        }
        .overlay {
            // MA5 叠加（Chart 中无法轻松多序列混合，用 overlay Path 画）
            GeometryReader { proxy in
                priceMAOverlay(points: ma5Points, proxy: proxy)
                    .stroke(Color.purple.opacity(0.75), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
            }
            .allowsHitTesting(false)
        }
    }

    // MARK: 成交量副图

    private var volumePane: some View {
        let maxVol = points.map { Double($0.volume) }.max() ?? 1
        return Chart(points) { point in
            let color: Color = point.price >= prevClose ? .red : .green
            BarMark(
                x: .value("时间", point.time),
                y: .value("量", Double(point.volume))
            )
            .foregroundStyle(color.opacity(0.7))
            .cornerRadius(1)
        }
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 2)) { value in
                AxisValueLabel(formatCompactVol(value.as(Double.self) ?? 0, max: maxVol))
                    .font(.system(size: 8, design: .monospaced))
            }
        }
        .chartYScale(domain: 0...max(1, maxVol))
    }

    // MARK: 辅助

    private var priceColor: Color {
        guard let first = points.first?.price, let last = points.last?.price else { return .gray }
        return changeColor(last - prevClose != 0 ? last - prevClose : last - first)
    }

    private var yDomain: ClosedRange<Double> {
        guard !points.isEmpty else { return 0...1 }
        let prices = points.map(\.price) + [prevClose > 0 ? prevClose : 0]
        let minP = prices.min() ?? 0
        let maxP = prices.max() ?? 1
        let padding = max(0.001, (maxP - minP) * 0.15)
        return (minP - padding)...(maxP + padding)
    }

    private func movingAverage(points: [TrendPoint], window: Int) -> [(time: Date, value: Double)] {
        guard !points.isEmpty else { return [] }
        var result: [(Date, Double)] = []
        result.reserveCapacity(points.count)
        var sum = 0.0
        for (idx, p) in points.enumerated() {
            sum += p.avgPrice > 0 ? p.avgPrice : p.price
            if idx >= window {
                let leaving = points[idx - window]
                sum -= leaving.avgPrice > 0 ? leaving.avgPrice : leaving.price
            }
            let count = min(window, idx + 1)
            result.append((p.time, sum / Double(count)))
        }
        return result
    }

    private func priceMAOverlay(points: [(time: Date, value: Double)], proxy: GeometryProxy) -> Path {
        guard points.count >= 2 else { return Path() }
        let xs = points.map(\.time)
        let ys = points.map(\.value)
        guard let xMin = xs.min(), let xMax = xs.max(), xMax > xMin else { return Path() }
        let yMin = yDomain.lowerBound, yMax = yDomain.upperBound
        let span = max(1e-9, yMax - yMin)
        let plotArea = proxy.frame(in: .local)
        func mapX(_ d: Date) -> CGFloat {
            plotArea.minX + CGFloat(d.timeIntervalSince(xMin) / xMax.timeIntervalSince(xMin)) * plotArea.width
        }
        func mapY(_ v: Double) -> CGFloat {
            plotArea.maxY - CGFloat((v - yMin) / span) * plotArea.height
        }
        var p = Path()
        for (i, y) in ys.enumerated() {
            let pt = CGPoint(x: mapX(xs[i]), y: mapY(y))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        return p
    }

    private func changeColor(_ value: Double) -> Color {
        if value > 0 { return .red }
        if value < 0 { return .green }
        return .secondary
    }

    private func formatCompact(_ value: Double) -> String {
        if value >= 1_000_000_000_000 { return String(format: "%.1f万亿", value / 1_000_000_000_000) }
        if value >= 100_000_000 { return String(format: "%.1f亿", value / 100_000_000) }
        if value >= 10_000 { return String(format: "%.1f万", value / 10_000) }
        return String(format: "%.0f", value)
    }

    private func formatCompactVol(_ value: Double, max: Double) -> String {
        // 成交量：根据数量级显示万手 / 亿手（A 股一手=100 股，这里直接显示股数量级缩写即可）
        let v = abs(max) >= 1e8 ? value / 1e8 : (abs(max) >= 1e4 ? value / 1e4 : value)
        let suffix = abs(max) >= 1e8 ? "亿" : (abs(max) >= 1e4 ? "万" : "")
        return String(format: "%.0f%@", v, suffix)
    }
}

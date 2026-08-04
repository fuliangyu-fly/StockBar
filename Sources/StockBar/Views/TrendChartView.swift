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
                    .frame(height: 120)
            } else {
                Chart(points) { point in
                    LineMark(
                        x: .value("时间", point.time),
                        y: .value("价格", point.price)
                    )
                    .foregroundStyle(priceColor)
                    .lineStyle(StrokeStyle(lineWidth: 1.5))

                    AreaMark(
                        x: .value("时间", point.time),
                        y: .value("价格", point.price)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [priceColor.opacity(0.15), priceColor.opacity(0.0)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    if let last = points.last, point.id == last.id {
                        PointMark(
                            x: .value("时间", point.time),
                            y: .value("价格", point.price)
                        )
                        .foregroundStyle(priceColor)
                        .symbolSize(20)
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisValueLabel()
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
                .frame(height: 80)
            }
        }
    }

    private var priceColor: Color {
        guard let first = points.first, let last = points.last else { return .gray }
        return last.price >= first.price ? .red : .green
    }

    private var yDomain: ClosedRange<Double> {
        guard !points.isEmpty else { return 0...1 }
        let prices = points.map(\.price)
        let minP = prices.min() ?? 0
        let maxP = prices.max() ?? 1
        let padding = max(0.01, (maxP - minP) * 0.1)
        return (minP - padding)...(maxP + padding)
    }
}
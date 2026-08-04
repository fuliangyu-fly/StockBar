import SwiftUI

struct MarketAnalysisView: View {
    @ObservedObject var state: AppState

    private var analysis: MarketAnalysis { state.marketAnalysis }
    private var sectors: [SectorQuote] {
        switch state.selectedSectorKind {
        case .industry:
            return analysis.industrySectors
        case .concept:
            return analysis.conceptSectors
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            Text("分析 v3")
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .trailing)
            summaryBlock
            indexBlock
            volumeBlock
            emotionBlock
            sectorHeader
            sectorList
            turnoverPreview
            riskLine
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
    }

    private var summaryBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(analysis.summary)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.primary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                MetricPill(label: "温度", value: "\(analysis.temperature)", tint: temperatureColor)
                MetricPill(label: "宽度", value: analysis.breadth.label, tint: breadthColor)
                Spacer()
                if let date = analysis.updatedAt {
                    Text(timeString(date))
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundColor(.secondary)
                }
            }

            HStack(spacing: 4) {
                Text("上涨 \(analysis.breadth.advancers)")
                    .foregroundColor(.red)
                Text("/")
                    .foregroundColor(.secondary)
                Text("下跌 \(analysis.breadth.decliners)")
                    .foregroundColor(.green)
                if analysis.breadth.unchanged > 0 {
                    Text("/")
                        .foregroundColor(.secondary)
                    Text("平 \(analysis.breadth.unchanged)")
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            .font(.system(size: 10, design: .monospaced))
        }
        .padding(8)
        .background(Color.primary.opacity(0.05))
        .cornerRadius(6)
    }

    private var indexBlock: some View {
        LazyVGrid(columns: [
            GridItem(.flexible(), spacing: 6),
            GridItem(.flexible(), spacing: 6)
        ], spacing: 6) {
            ForEach(state.indexes) { index in
                IndexMiniTile(index: index)
            }
        }
    }

    private var volumeBlock: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("市场成交")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.secondary)

            HStack(spacing: 6) {
                MetricBox(title: "今日成交额", value: formatAmount(analysis.volume.totalAmount), subvalue: "沪深两市 RMB")
                MetricBox(title: "5日量比", value: formatOptionalRatio(analysis.volume.volumeRatio5d), subvalue: formatAverageVolume(analysis.volume.averageVolume5d))
            }

            HStack(spacing: 6) {
                MetricBox(title: "较昨成交量", value: formatOptionalPct(analysis.volume.volumeChangePct), subvalue: formatPreviousVolume(analysis.volume.previousVolume))
                MetricBox(title: "量能状态", value: analysis.volume.label.rawValue, subvalue: "基于历史量")
            }
        }
    }

    private var sectorHeader: some View {
        HStack {
            Picker("", selection: Binding(
                get: { state.selectedSectorKind },
                set: { state.updateSelectedSectorKind($0) }
            )) {
                Text("行业").tag(SectorKind.industry)
                Text("概念").tag(SectorKind.concept)
            }
            .pickerStyle(.segmented)
            .frame(width: 112)

            Spacer()

            Text("涨幅榜")
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondary)
        }
    }

    private var emotionBlock: some View {
        let emotion = analysis.shortTermEmotion
        return HStack(spacing: 6) {
            MetricBox(title: "涨停/跌停", value: "\(emotion.limitUpCount)/\(emotion.limitDownCount)", subvalue: emotion.speculationLabel)
            MetricBox(title: "上涨/下跌", value: "\(analysis.breadth.advancers)/\(analysis.breadth.decliners)", subvalue: analysis.breadth.label)
        }
    }

    private var sectorList: some View {
        VStack(spacing: 4) {
            if sectors.isEmpty {
                Text("板块数据加载中")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.primary.opacity(0.035))
                    .cornerRadius(6)
            } else {
                ForEach(sectors.prefix(8)) { sector in
                    SectorRankRow(sector: sector)
                }
            }
        }
    }

    private var riskLine: some View {
        Text(riskText)
            .font(.system(size: 10))
            .foregroundColor(.secondary)
            .lineLimit(2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 2)
    }

    private var turnoverPreview: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text("成交额榜")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.secondary)
                Spacer()
                Text("打开分析看完整列表")
                    .font(.system(size: 9))
                    .foregroundColor(.secondary.opacity(0.75))
            }
            if analysis.turnoverTop.isEmpty {
                Text("成交额榜数据暂不可用")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.primary.opacity(0.035))
                    .cornerRadius(6)
            } else {
                ForEach(Array(analysis.turnoverTop.prefix(3).enumerated()), id: \.element.id) { offset, stock in
                    HStack(spacing: 5) {
                        Text("\(offset + 1)")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(.secondary)
                            .frame(width: 12, alignment: .trailing)
                        Text(stock.name)
                            .font(.system(size: 10, weight: .medium))
                            .lineLimit(1)
                        Spacer()
                        Text(String(format: "%+.1f%%", stock.changePct))
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .foregroundColor(stock.changePct >= 0 ? .red : .green)
                        Text(formatAmount(stock.amount))
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundColor(.secondary)
                            .frame(width: 58, alignment: .trailing)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(Color.primary.opacity(0.03))
                    .cornerRadius(6)
                }
            }
        }
    }

    private var riskText: String {
        if analysis.volume.label == .light, analysis.temperature >= 60 {
            return "风险：缩量上涨，热点持续性需要确认。"
        }
        if analysis.temperature >= 75 {
            return "风险：热度较高，追高注意盘中分歧。"
        }
        if analysis.breadth.label == "普跌" {
            return "风险：下跌扩散，控制观察仓位。"
        }
        return "提示：结合成交额和上涨家数判断热点扩散。"
    }

    private var temperatureColor: Color {
        if analysis.temperature >= 70 { return .red }
        if analysis.temperature <= 35 { return .green }
        return .orange
    }

    private var breadthColor: Color {
        switch analysis.breadth.label {
        case "普涨", "偏强":
            return .red
        case "偏弱", "普跌":
            return .green
        default:
            return .orange
        }
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f.string(from: date)
    }
}

private struct MetricPill: View {
    let label: String
    let value: String
    let tint: Color

    var body: some View {
        HStack(spacing: 3) {
            Text(label)
                .foregroundColor(.secondary)
            Text(value)
                .foregroundColor(tint)
                .fontWeight(.semibold)
        }
        .font(.system(size: 10))
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(tint.opacity(0.08))
        .cornerRadius(5)
    }
}

private struct MetricBox: View {
    let title: String
    let value: String
    let subvalue: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 9))
                .foregroundColor(.secondary)
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(subvalue)
                .font(.system(size: 8))
                .foregroundColor(.secondary.opacity(0.75))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(6)
        .background(Color.primary.opacity(0.045))
        .cornerRadius(6)
    }
}

private struct IndexMiniTile: View {
    let index: IndexQuote

    private var color: Color {
        if index.changePct > 0 { return .red }
        if index.changePct < 0 { return .green }
        return .gray
    }

    var body: some View {
        HStack(spacing: 5) {
            Text(index.name)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(.secondary)
                .lineLimit(1)
            Spacer(minLength: 2)
            Text(String(format: "%+.2f%%", index.changePct))
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor(color)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 6)
        .padding(.vertical, 5)
        .background(color.opacity(0.06))
        .cornerRadius(6)
    }
}

private struct SectorRankRow: View {
    let sector: SectorQuote

    private var color: Color {
        if sector.changePct > 0 { return .red }
        if sector.changePct < 0 { return .green }
        return .gray
    }

    var body: some View {
        HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(sector.name)
                        .font(.system(size: 11, weight: .medium))
                        .lineLimit(1)
                    Text(String(format: "%+.2f%%", sector.changePct))
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundColor(color)
                    Spacer()
                    Text(formatAmount(sector.amount))
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundColor(.secondary)
                }

                HStack(spacing: 4) {
                    if let name = sector.leadingStockName, !name.isEmpty, name != "-" {
                        Text(name)
                        if let pct = sector.leadingStockChangePct {
                            Text(String(format: "%+.1f%%", pct))
                                .foregroundColor(color)
                        }
                    } else {
                        Text("领涨股 --")
                    }
                    Spacer()
                    if let advancers = sector.advancers, let decliners = sector.decliners {
                        Text("涨\(advancers) 跌\(decliners)")
                    } else if let count = sector.advancers {
                        Text("\(count)只")
                    }
                }
                .font(.system(size: 9))
                .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .background(Color.primary.opacity(0.035))
        .cornerRadius(6)
    }
}

func formatAmount(_ value: Double) -> String {
    guard value > 0 else { return "--" }
    let yi = value / 100_000_000
    if yi >= 10_000 {
        return String(format: "%.2f万亿", yi / 10_000)
    }
    if yi >= 100 {
        return String(format: "%.0f亿", yi)
    }
    return String(format: "%.1f亿", yi)
}

func formatOptionalPct(_ value: Double?) -> String {
    guard let value else { return "--" }
    return String(format: "%+.1f%%", value)
}

func formatOptionalRatio(_ value: Double?) -> String {
    guard let value else { return "--" }
    return String(format: "%.2fx", value)
}

func formatRate(_ value: Double?) -> String {
    guard let value else { return "--" }
    return String(format: "%.0f%%", value * 100)
}

func formatAverageAmount(_ value: Double?) -> String {
    guard let value, value > 0 else { return "均额 --" }
    return formatAmount(value)
}

func formatOptionalNumber(_ value: Double?) -> String {
    guard let value else { return "--" }
    if abs(value) >= 1000 {
        return String(format: "%.0f", value)
    }
    return String(format: "%.2f", value)
}

func formatSignedAmount(_ value: Double?) -> String {
    guard let value else { return "--" }
    let prefix = value > 0 ? "+" : ""
    return "\(prefix)\(formatAmount(value))"
}

private func formatPreviousVolume(_ value: Double?) -> String {
    guard let value, value > 0 else { return "昨量 --" }
    return String(format: "昨 %.1f亿", value / 100_000_000)
}

private func formatAverageVolume(_ value: Double?) -> String {
    guard let value, value > 0 else { return "均量 --" }
    return String(format: "均 %.1f亿", value / 100_000_000)
}

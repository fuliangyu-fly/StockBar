import SwiftUI

struct PortfolioSummaryView: View {
    let positions: [PortfolioPosition]
    let dailyProfit: (PortfolioPosition) -> Double?
    let totalDailyProfit: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text("持仓当日收益")
                    .font(.system(size: 10, weight: .semibold))
                Spacer()
                Text(profitText(totalDailyProfit))
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundColor(profitColor(totalDailyProfit))
            }

            ForEach(positions) { position in
                HStack(spacing: 6) {
                    Text(position.name)
                        .lineLimit(1)
                    Text("持股 \(sharesText(position.shares))")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(profitText(dailyProfit(position)))
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(profitColor(dailyProfit(position)))
                }
                .font(.system(size: 10))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
    }

    private func sharesText(_ shares: Double) -> String {
        if shares >= 10_000 {
            return String(format: "%.2f万股", shares / 10_000)
        }
        return String(format: "%.0f股", shares)
    }

    private func profitText(_ value: Double?) -> String {
        guard let value else { return "--" }
        return String(format: "%+.2f元", value)
    }

    private func profitColor(_ value: Double?) -> Color {
        guard let value else { return .secondary }
        if value > 0 { return .red }
        if value < 0 { return .green }
        return .secondary
    }
}

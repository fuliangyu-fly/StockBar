import SwiftUI

struct StockRowView: View {
    let quote: StockQuote
    let isSelected: Bool

    private var changeColor: Color {
        let pct = quote.changePct
        if pct > 0 { return .red }
        if pct < 0 { return .green }
        return .gray
    }

    private var arrow: String {
        let pct = quote.changePct
        if pct > 0 { return "▲" }
        if pct < 0 { return "▼" }
        return "─"
    }

    var body: some View {
        HStack(spacing: 6) {
            Text(arrow)
                .font(.system(size: 10))
                .foregroundColor(changeColor)
                .frame(width: 14, alignment: .center)

            Text(quote.name)
                .font(.system(size: 12))
                .lineLimit(1)
                .frame(width: 60, alignment: .leading)

            Spacer()

            Text(String(format: "%.2f", quote.price))
                .font(.system(size: 12, weight: .medium, design: .monospaced))

            Text(String(format: "%+.2f%%", quote.changePct))
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(changeColor)
                .frame(width: 60, alignment: .trailing)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(isSelected ? Color.primary.opacity(0.06) : Color.clear)
        .cornerRadius(4)
    }
}
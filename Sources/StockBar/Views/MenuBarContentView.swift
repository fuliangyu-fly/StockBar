import SwiftUI

struct MenuBarContentView: View {
    @ObservedObject var state: AppState
    let selectStock: (Int) -> Void
    let quit: () -> Void
    let openSettings: () -> Void
    let openAnalysis: () -> Void
    @State private var draggingStockCode: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("StockBar")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
                Spacer()
                Text(timeString)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)

            Divider()

            Picker("", selection: Binding(
                get: { state.selectedPanel },
                set: { state.updateSelectedPanel($0) }
            )) {
                Text("自选").tag(ContentPanel.watchlist)
                Text("大盘").tag(ContentPanel.market)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)

            Divider()

            // Index bar
            if state.selectedPanel == .watchlist, !state.indexes.isEmpty {
                HStack(spacing: 0) {
                    ForEach(state.indexes) { index in
                        IndexBadge(index: index)
                        if index.id != state.indexes.last?.id {
                            Spacer()
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)

                Divider()
            }

            if state.selectedPanel == .watchlist, !state.config.positions.isEmpty {
                PortfolioSummaryView(
                    positions: state.config.positions,
                    dailyProfit: { state.dailyProfit(for: $0) },
                    totalDailyProfit: state.positionDailyProfit
                )

                Divider()
            }

            if state.selectedPanel == .watchlist {
                ScrollView {
                    VStack(spacing: 6) {
                        if state.quotes.isEmpty {
                            // Show configured stocks as placeholders while loading
                            ForEach(Array(state.config.stocks.enumerated()), id: \.element.id) { idx, stock in
                                PlaceholderCard(
                                    name: stock.name,
                                    isSelected: idx == state.selectedIndex,
                                    isDragging: draggingStockCode == stock.tencentCode,
                                    selectStock: { selectStock(idx) },
                                    beginDrag: {
                                        draggingStockCode = stock.tencentCode
                                        return NSItemProvider(object: stock.tencentCode as NSString)
                                    },
                                    removeStock: { state.removeStock(at: idx) }
                                )
                                .modifier(StockDropModifier(
                                    stockCode: stock.tencentCode,
                                    draggingStockCode: $draggingStockCode,
                                    moveStock: state.moveStock
                                ))
                            }
                        } else {
                            ForEach(Array(state.quotes.enumerated()), id: \.element.id) { idx, quote in
                                StockCardView(
                                    idx: idx,
                                    quote: quote,
                                    isSelected: idx == state.selectedIndex,
                                    isExpanded: state.expandedCodes.contains(quote.code),
                                    isDragging: draggingStockCode == quote.code,
                                    selectStock: { selectStock(idx) },
                                    beginDrag: {
                                        draggingStockCode = quote.code
                                        return NSItemProvider(object: quote.code as NSString)
                                    },
                                    toggleExpand: { state.toggleExpanded(quote.code) },
                                    removeStock: { state.removeStock(at: idx) }
                                )
                                .modifier(StockDropModifier(
                                    stockCode: quote.code,
                                    draggingStockCode: $draggingStockCode,
                                    moveStock: state.moveStock
                                ))
                            }
                        }
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 6)
                }
                .frame(maxHeight: 500)
            } else {
                ScrollView {
                    MarketAnalysisView(state: state)
                }
                .frame(maxHeight: 500)
            }

            Divider()

            HStack {
                Button(action: openSettings) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .padding(.leading, 12)

                Spacer()

                Button(action: openAnalysis) {
                    Text("分析 v3")
                        .font(.system(size: 11, weight: .medium))
                }
                .buttonStyle(.plain)

                Spacer()

                Button(action: quit) {
                    Text("退出")
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .padding(.trailing, 12)
            }
            .padding(.vertical, 6)
        }
        .frame(width: 320)
        .background(.ultraThinMaterial)
    }

    private var timeString: String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f.string(from: Date())
    }
}

private struct DragHandle: View {
    let beginDrag: () -> NSItemProvider

    var body: some View {
        Image(systemName: "line.3.horizontal")
            .font(.system(size: 10, weight: .medium))
            .foregroundColor(.secondary.opacity(0.65))
            .frame(width: 16, height: 18)
            .contentShape(Rectangle())
            .onDrag(beginDrag)
    }
}

private struct StockDropModifier: ViewModifier {
    let stockCode: String
    @Binding var draggingStockCode: String?
    let moveStock: (String, String) -> Void

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .opacity(draggingStockCode == stockCode ? 0.55 : 1)
            .onDrop(
                of: [.text],
                delegate: StockDropDelegate(
                    targetCode: stockCode,
                    draggingStockCode: $draggingStockCode,
                    moveStock: moveStock
                )
            )
    }
}

private struct StockDropDelegate: DropDelegate {
    let targetCode: String
    @Binding var draggingStockCode: String?
    let moveStock: (String, String) -> Void

    func dropEntered(info: DropInfo) {
        guard let sourceCode = draggingStockCode, sourceCode != targetCode else { return }
        moveStock(sourceCode, targetCode)
    }

    func performDrop(info: DropInfo) -> Bool {
        draggingStockCode = nil
        return true
    }

    func dropExited(info: DropInfo) {}

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }
}

// MARK: - Stock Card

struct StockCardView: View {
    let idx: Int
    let quote: StockQuote
    let isSelected: Bool
    let isExpanded: Bool
    let isDragging: Bool
    let selectStock: () -> Void
    let beginDrag: () -> NSItemProvider
    let toggleExpand: () -> Void
    let removeStock: () -> Void

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 4) {
                DragHandle(beginDrag: beginDrag)

                // Color dot as select indicator
                Button(action: selectStock) {
                    Circle()
                        .fill(changeColor)
                        .frame(width: 5, height: 5)
                }
                .buttonStyle(.plain)

                // Stock name toggles between the compact quote row and the intraday chart.
                Button(action: toggleExpand) {
                    Text(quote.name)
                        .font(.system(size: 11, weight: isSelected ? .bold : .regular))
                        .lineLimit(1)
                        .padding(.vertical, 4)
                        .padding(.horizontal, 2)
                }
                .buttonStyle(.plain)
                .contentShape(Rectangle())

                Text(String(format: "%.2f", quote.price))
                    .font(.system(size: 11, weight: .medium, design: .monospaced))

                Text(String(format: "%+.2f%%", quote.changePct))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(changeColor)

                Spacer()

                Button(action: removeStock) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary.opacity(0.5))
                }
                .buttonStyle(.plain)
                .contentShape(Rectangle())
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 2)

            if isExpanded, !quote.trendPoints.isEmpty {
                TrendChartView(points: quote.trendPoints, prevClose: quote.prevClose)
                    .frame(height: 100)
                    .padding(.horizontal, 4)
            } else if isExpanded {
                Text("加载中...")
                    .font(.system(size: 9))
                    .foregroundColor(.secondary.opacity(0.5))
                    .frame(height: 30)
            } else {
                compactQuoteView
            }
        }
        .padding(.vertical, 4)
        .background(isDragging ? Color.accentColor.opacity(0.08) : (isSelected ? Color.primary.opacity(0.05) : Color.clear))
        .cornerRadius(6)
    }

    private var compactQuoteView: some View {
        HStack(spacing: 8) {
            Text("最新")
                .font(.system(size: 9))
                .foregroundColor(.secondary)

            Text(String(format: "%.2f", quote.price))
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(changeColor)
                .lineLimit(1)

            Text(String(format: "%+.2f", quote.changeAmt))
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(changeColor)

            Text(String(format: "%+.2f%%", quote.changePct))
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor(changeColor)

            Spacer()
        }
        .frame(height: 24)
        .padding(.horizontal, 8)
        .background(changeColor.opacity(0.06))
        .cornerRadius(6)
        .padding(.horizontal, 4)
    }

    private var changeColor: Color {
        if quote.changePct > 0 { return .red }
        if quote.changePct < 0 { return .green }
        return .gray
    }
}

struct DetailRow: View {
    let label: String
    let value: String
    var valueColor: Color = .primary

    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 9))
                .foregroundColor(.secondary)
                .frame(width: 24, alignment: .leading)
            Spacer()
            Text(value)
                .font(.system(size: 9, design: .monospaced))
                .foregroundColor(valueColor)
        }
    }
}

// MARK: - Placeholder Card

struct PlaceholderCard: View {
    let name: String
    let isSelected: Bool
    let isDragging: Bool
    let selectStock: () -> Void
    let beginDrag: () -> NSItemProvider
    let removeStock: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            DragHandle(beginDrag: beginDrag)

            Button(action: selectStock) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.gray)
                        .frame(width: 5, height: 5)
                    Text(name)
                        .font(.system(size: 11, weight: isSelected ? .bold : .regular))
                        .lineLimit(1)
                }
            }
            .buttonStyle(.plain)

            Spacer()

            Button(action: removeStock) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary.opacity(0.5))
            }
            .buttonStyle(.plain)
            .contentShape(Rectangle())

            Text("--")
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(isDragging ? Color.accentColor.opacity(0.08) : (isSelected ? Color.primary.opacity(0.05) : Color.clear))
        .cornerRadius(6)
    }
}

// MARK: - Index Badge

struct IndexBadge: View {
    let index: IndexQuote

    private var idxColor: Color {
        if index.changePct > 0 { return .red }
        if index.changePct < 0 { return .green }
        return .gray
    }

    var body: some View {
        VStack(spacing: 1) {
            Text(index.name)
                .font(.system(size: 8))
                .foregroundColor(.secondary)
                .lineLimit(1)
            Text(String(format: "%.0f", index.price))
                .font(.system(size: 10, weight: .medium, design: .monospaced))
            Text(String(format: "%+.2f%%", index.changePct))
                .font(.system(size: 9, design: .monospaced))
                .foregroundColor(idxColor)
        }
    }
}

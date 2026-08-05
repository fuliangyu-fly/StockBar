import SwiftUI
import Charts

private enum AnalysisWindowTab: String, CaseIterable, Hashable {
    case overview = "总览"
    case sectors = "板块"
    case sectorDetail = "板块详情"
    case emotion = "情绪"
    case watchlist = "自选"
    case stockDetail = "个股"
    case portfolio = "持仓"
    case research = "研究"
    case intel = "资讯"
    case library = "资料"
    case usMarket = "美股"
    case macro = "宏观"
    case data = "数据"

    var group: String {
        switch self {
        case .overview, .sectors, .sectorDetail, .emotion, .usMarket, .macro:
            return "盘中"
        case .watchlist, .stockDetail, .portfolio:
            return "组合"
        case .research, .intel, .library:
            return "研究"
        case .data:
            return "系统"
        }
    }
}

struct MarketAnalysisWindowView: View {
    @ObservedObject var state: AppState
    let refresh: () -> Void
    @State private var selectedTab: AnalysisWindowTab = .overview

    private var analysis: MarketAnalysis { state.marketAnalysis }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                header
            }
            .padding(20)

            Divider()

            HStack(alignment: .top, spacing: 0) {
                sidebar
                    .frame(width: 132)
                    .padding(.vertical, 14)
                    .padding(.horizontal, 12)
                    .background(Color.primary.opacity(0.025))

                Divider()

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        tabHeader
                        tabContent
                        disclaimer
                    }
                    .padding(20)
                }
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(["盘中", "组合", "研究", "系统"], id: \.self) { group in
                VStack(alignment: .leading, spacing: 6) {
                    Text(group)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.secondary)
                    ForEach(AnalysisWindowTab.allCases.filter { $0.group == group }, id: \.self) { tab in
                        Button(action: { selectedTab = tab }) {
                            HStack {
                                Text(tab.rawValue)
                                    .font(.system(size: 12, weight: selectedTab == tab ? .semibold : .regular))
                                Spacer()
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(selectedTab == tab ? Color.accentColor.opacity(0.16) : Color.clear)
                            .foregroundColor(selectedTab == tab ? .primary : .secondary)
                            .cornerRadius(6)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Spacer()
        }
    }

    private var tabHeader: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(selectedTab.rawValue)
                .font(.system(size: 18, weight: .semibold))
            Text(selectedTab.group)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.secondary)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Color.primary.opacity(0.06))
                .cornerRadius(5)
            Spacer()
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .overview:
            overviewTab
        case .sectors:
            sectorsTab
        case .sectorDetail:
            sectorDetailTab
        case .emotion:
            emotionTab
        case .watchlist:
            watchlistTab
        case .stockDetail:
            stockDetailTab
        case .portfolio:
            portfolioTab
        case .research:
            researchTab
        case .intel:
            intelTab
        case .library:
            libraryTab
        case .usMarket:
            usMarketTab
        case .macro:
            macroTab
        case .data:
            dataTab
        }
    }

    private var overviewTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            summaryGrid
            diagnosisPanel
            HStack(alignment: .top, spacing: 14) {
                indexPanel
                globalPanel
            }
            HStack(alignment: .top, spacing: 14) {
                turnoverHistoryPanel
                signalPanel
            }
            HStack(alignment: .top, spacing: 14) {
                marketStructurePanel
                broadETFPanel
            }
            marketDistributionPanel
            intradayTimelinePanel
        }
    }

    private var sectorsTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectorHeatmapPanel
            sectorPersistencePanel
            sectorMatrixPanel
            sectorRadarPanel
            sectorScorePanel
            HStack(alignment: .top, spacing: 14) {
                sectorRotationPanel
                sectorFundFlowPanel
            }
            HStack(alignment: .top, spacing: 14) {
                sectorPanel(title: "行业板块", sectors: analysis.industrySectors)
                sectorPanel(title: "概念板块", sectors: analysis.conceptSectors)
            }
        }
    }

    private var sectorDetailTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectorDetailPanel
            HStack(alignment: .top, spacing: 14) {
                sectorConstituentPanel
                sectorEventPanel
            }
        }
    }

    private var emotionTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                emotionPanel
                limitUpStocksPanel
            }
            turnoverPanel
        }
    }

    private var watchlistTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            watchlistDiagnosticsPanel
            watchlistSectorLinkPanel
            watchlistPanel
        }
    }

    private var stockDetailTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            stockDetailOverviewPanel
            stockTechnicalPanel
            stockDetailHistoryPanel
            HStack(alignment: .top, spacing: 14) {
                stockEventPanel
                stockCapitalPanel
            }
        }
    }

    private var portfolioTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            portfolioSummaryPanel
            portfolioRiskPanel
            portfolioExposurePanel
        }
    }

    private var researchTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                riskRadarPanel
                screenPanel
            }
            signalReviewPanel
            ruleBacktestPanel
            newsPanel
            valuationOverviewPanel
            HStack(alignment: .top, spacing: 14) {
                fundamentalsPanel
                researchSummaryPanel
            }
            reviewIndexPanel
        }
    }

    private var intelTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            newsRadarPanel
            newsPanel
        }
    }

    private var libraryTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            researchCoveragePanel
            localResearchLibraryPanel
            researchNotesPanel
        }
    }

    private var usMarketTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            usHistoryPanel
            usSectorHeatmapPanel
            HStack(alignment: .top, spacing: 14) {
                usSectorPanel
                globalPanel
            }
            broadETFPanel
        }
    }

    private var macroTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            macroIndicatorPanel
            HStack(alignment: .top, spacing: 14) {
                globalPanel
                usHistoryPanel
            }
        }
    }

    private var dataTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            sourcePanel
            sourceHealthPanel
            dataReliabilityPanel
            exportReviewPanel
            alertHistoryPanel
            dailyReviewPanel
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("大盘分析 v3 · 外围/资金/连板")
                    .font(.system(size: 22, weight: .semibold))
                Text(analysis.summary)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            Spacer()
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .trailing, spacing: 4) {
                    Text("市场温度")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    Text("\(analysis.temperature)")
                        .font(.system(size: 28, weight: .bold, design: .monospaced))
                        .foregroundColor(temperatureColor)
                    if let date = analysis.updatedAt {
                        Text(timeString(date))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }
                Button(action: refresh) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 14, weight: .semibold))
                }
                .buttonStyle(.bordered)
                .help("强制刷新大盘分析数据")
            }
        }
    }

    private var summaryGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
            AnalysisMetricCard(title: "市场状态", value: analysis.marketStateLabel, note: "规则综合诊断", tint: temperatureColor)
            AnalysisMetricCard(title: "今日成交额", value: formatAmount(analysis.volume.totalAmount), note: "沪深两市 RMB", tint: .blue)
            AnalysisMetricCard(title: "上涨 / 下跌", value: "\(analysis.breadth.advancers) / \(analysis.breadth.decliners)", note: analysis.breadth.label, tint: breadthColor)
            AnalysisMetricCard(title: "5日额比", value: formatOptionalRatio(analysis.volume.amountRatio5d), note: formatOptionalPct(analysis.volume.amountChangePct), tint: .orange)
            AnalysisMetricCard(title: "短线阶段", value: analysis.emotionStage, note: "涨停 \(analysis.shortTermEmotion.limitUpCount)", tint: emotionColor)
        }
    }

    private var diagnosisPanel: some View {
        AnalysisPanel(title: "规则摘要") {
            VStack(alignment: .leading, spacing: 10) {
                Text(analysis.aiStyleBriefing)
                    .font(.system(size: 13))
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(alignment: .top, spacing: 10) {
                    InsightLine(title: "成交额", text: analysis.volumeInsight, tint: .blue)
                    InsightLine(title: "涨跌家数", text: analysis.breadthInsight, tint: breadthColor)
                }
            }
        }
    }

    private var signalPanel: some View {
        AnalysisPanel(title: "异常提醒候选") {
            VStack(spacing: 8) {
                ForEach(analysis.marketSignals) { signal in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(signalColor(signal.level))
                            .frame(width: 8, height: 8)
                            .padding(.top, 5)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(signal.title)
                                .font(.system(size: 12, weight: .semibold))
                            Text(signal.detail)
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                                .lineLimit(3)
                        }
                        Spacer()
                    }
                    .padding(8)
                    .background(signalColor(signal.level).opacity(0.07))
                    .cornerRadius(6)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var marketStructurePanel: some View {
        AnalysisPanel(title: "市场结构") {
            VStack(spacing: 8) {
                let distribution = analysis.distribution
                let hotStocks = distribution.upFivePctCount
                let weakStocks = distribution.downFivePctCount
                let redRatio = analysis.breadth.total > 0 ? Double(analysis.breadth.advancers) / Double(analysis.breadth.total) : 0
                CompactMetric(title: "红盘占比", value: redRatio > 0 ? String(format: "%.0f%%", redRatio * 100) : "--", tint: breadthColor)
                CompactMetric(title: "涨超5%", value: "\(hotStocks)", tint: hotStocks >= 50 ? .red : .orange)
                CompactMetric(title: "跌超5%", value: "\(weakStocks)", tint: weakStocks >= 50 ? .green : .gray)
                CompactMetric(title: "中位数", value: formatOptionalPct(distribution.medianChangePct), tint: changeColor(distribution.medianChangePct ?? 0))
                Text(structureText(hotStocks: hotStocks, weakStocks: weakStocks, redRatio: redRatio))
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var marketDistributionPanel: some View {
        AnalysisPanel(title: "全市场强弱榜") {
            HStack(alignment: .top, spacing: 12) {
                stockRankColumn(title: "强势", stocks: analysis.distribution.strongStocks, tint: .red)
                stockRankColumn(title: "弱势", stocks: analysis.distribution.weakStocks, tint: .green)
                stockRankColumn(title: "成交活跃", stocks: analysis.distribution.activeStocks, tint: .blue)
            }
        }
    }

    private func stockRankColumn(title: String, stocks: [TurnoverStock], tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(tint)
            if stocks.isEmpty {
                EmptyAnalysisRow(text: "暂无数据")
            } else {
                ForEach(stocks.prefix(8)) { stock in
                    HStack(spacing: 6) {
                        Text(stock.name)
                            .font(.system(size: 11, weight: .medium))
                            .lineLimit(1)
                        Spacer()
                        Text(String(format: "%+.2f%%", stock.changePct))
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(changeColor(stock.changePct))
                        Text(formatAmount(stock.amount))
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(.secondary)
                            .frame(width: 62, alignment: .trailing)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(tint.opacity(0.06))
        .cornerRadius(6)
    }

    private var broadETFPanel: some View {
        AnalysisPanel(title: "ETF / 宽基观察") {
            VStack(spacing: 8) {
                let etfs = state.quotes.filter { isETFQuote($0) }
                let broad = analysis.broadETFs
                if etfs.isEmpty && broad.isEmpty && state.indexes.isEmpty {
                    EmptyAnalysisRow(text: "暂无 ETF 或宽基指数数据")
                } else {
                    ForEach(state.indexes.prefix(4)) { index in
                        HStack {
                            Text(index.name)
                                .font(.system(size: 12, weight: .medium))
                            Spacer()
                            Text(String(format: "%+.2f%%", index.changePct))
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundColor(changeColor(index.changePct))
                            Text(formatAmount(index.amount))
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                    }
                    if !broad.isEmpty {
                        Divider()
                        ForEach(broad.prefix(8)) { quote in
                            HStack {
                                Text(quote.name)
                                    .font(.system(size: 12, weight: .medium))
                                Spacer()
                                Text(String(format: "%.3f", quote.price))
                                    .font(.system(size: 11, design: .monospaced))
                                Text(String(format: "%+.2f%%", quote.changePct))
                                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                    .foregroundColor(changeColor(quote.changePct))
                                Text(formatAmount(quote.amount))
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.secondary)
                                    .frame(width: 72, alignment: .trailing)
                            }
                        }
                    }
                    if !etfs.isEmpty {
                        Divider()
                        ForEach(etfs.prefix(6)) { quote in
                            HStack {
                                Text(quote.name)
                                    .font(.system(size: 12, weight: .medium))
                                Spacer()
                                Text(String(format: "%+.2f%%", quote.changePct))
                                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                    .foregroundColor(changeColor(quote.changePct))
                                Text(formatAmount(quote.amount))
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var usHistoryPanel: some View {
        AnalysisPanel(title: "美股历史分析") {
            VStack(alignment: .leading, spacing: 10) {
                let histories = analysis.globalHistories.filter { $0.region == "美股" }
                if histories.isEmpty {
                    EmptyAnalysisRow(text: "美股历史数据暂不可用")
                } else {
                    Chart(histories) { history in
                        ForEach(history.points.suffix(30)) { point in
                            LineMark(
                                x: .value("日期", point.date),
                                y: .value("点位", point.amount),
                                series: .value("指数", history.name)
                            )
                            .foregroundStyle(by: .value("指数", history.name))
                        }
                    }
                    .chartXAxis {
                        AxisMarks(values: .automatic(desiredCount: 5)) { _ in
                            AxisValueLabel()
                                .font(.system(size: 9))
                        }
                    }
                    .frame(height: 180)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                        ForEach(histories) { history in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(history.name)
                                    .font(.system(size: 12, weight: .semibold))
                                Text(formatOptionalPct(history.changePct30d))
                                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                                    .foregroundColor(changeColor(history.changePct30d ?? 0))
                                Text("日波动 \(formatOptionalPct(history.volatility))")
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(9)
                            .background(changeColor(history.changePct30d ?? 0).opacity(0.07))
                            .cornerRadius(6)
                        }
                    }

                    Text(usHistorySummary(histories))
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(8)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(6)
                }
            }
        }
    }

    private var usSectorPanel: some View {
        AnalysisPanel(title: "美股板块 ETF") {
            VStack(spacing: 8) {
                if analysis.usSectors.isEmpty {
                    EmptyAnalysisRow(text: "美股板块 ETF 数据暂不可用")
                } else {
                    ForEach(analysis.usSectors.sorted { $0.changePct > $1.changePct }) { sector in
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(sector.name)
                                    .font(.system(size: 12, weight: .medium))
                                Text(sector.etfCode)
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Text("30日 \(formatOptionalPct(sector.changePct30d))")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(changeColor(sector.changePct30d ?? 0))
                            Text(String(format: "%.2f", sector.price))
                                .font(.system(size: 11, design: .monospaced))
                            Text(String(format: "%+.2f%%", sector.changePct))
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundColor(changeColor(sector.changePct))
                                .frame(width: 66, alignment: .trailing)
                        }
                        .padding(8)
                        .background(changeColor(sector.changePct).opacity(0.06))
                        .cornerRadius(6)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var usSectorHeatmapPanel: some View {
        AnalysisPanel(title: "美股板块热力图") {
            if analysis.usSectors.isEmpty {
                EmptyAnalysisRow(text: "美股板块 ETF 数据暂不可用")
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                    ForEach(analysis.usSectors.sorted { $0.changePct > $1.changePct }) { sector in
                        HeatmapTile(
                            title: sector.name,
                            value: String(format: "%+.2f%%", sector.changePct),
                            subvalue: "30日 \(formatOptionalPct(sector.changePct30d))",
                            tint: heatmapColor(changePct: sector.changePct, score: nil)
                        )
                    }
                }
            }
        }
    }

    private var indexPanel: some View {
        AnalysisPanel(title: "大盘指数") {
            VStack(spacing: 8) {
                if state.indexes.isEmpty {
                    EmptyAnalysisRow(text: "指数数据加载中")
                } else {
                    ForEach(state.indexes) { index in
                        HStack {
                            Text(index.name)
                                .font(.system(size: 12, weight: .medium))
                            Spacer()
                            Text(String(format: "%.2f", index.price))
                                .font(.system(size: 12, design: .monospaced))
                            Text(String(format: "%+.2f%%", index.changePct))
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundColor(changeColor(index.changePct))
                            Text(formatAmount(index.amount))
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(.secondary)
                                .frame(width: 82, alignment: .trailing)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var globalPanel: some View {
        AnalysisPanel(title: "外围市场") {
            VStack(spacing: 8) {
                if analysis.globalMarkets.isEmpty {
                    EmptyAnalysisRow(text: "外围指数暂不可用")
                } else {
                    ForEach(analysis.globalMarkets) { quote in
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(quote.name)
                                    .font(.system(size: 12, weight: .medium))
                                Text(quote.region)
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Text(formatOptionalNumber(quote.price))
                                .font(.system(size: 12, design: .monospaced))
                            Text(formatOptionalPct(quote.changePct))
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundColor(changeColor(quote.changePct ?? 0))
                                .frame(width: 66, alignment: .trailing)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var watchlistPanel: some View {
        AnalysisPanel(title: "自选相对大盘") {
            VStack(spacing: 8) {
                if state.quotes.isEmpty {
                    EmptyAnalysisRow(text: "自选行情加载中")
                } else {
                    let benchmark = state.indexes.first { $0.code == "000001" }?.changePct ?? 0
                    ForEach(state.quotes.prefix(8)) { quote in
                        HStack(spacing: 8) {
                            Text(quote.name)
                                .font(.system(size: 12, weight: .medium))
                                .lineLimit(1)
                            Spacer()
                            Text(String(format: "%+.2f%%", quote.changePct))
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundColor(changeColor(quote.changePct))
                            Text(String(format: "相对%+.2f", quote.changePct - benchmark))
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(changeColor(quote.changePct - benchmark))
                                .frame(width: 72, alignment: .trailing)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var watchlistDiagnosticsPanel: some View {
        AnalysisPanel(title: "自选诊断") {
            VStack(spacing: 8) {
                if state.quotes.isEmpty {
                    EmptyAnalysisRow(text: "自选行情加载中")
                } else {
                    let benchmark = state.indexes.first { $0.code == "000001" }?.changePct ?? 0
                    ForEach(state.quotes.prefix(12)) { quote in
                        let relative = quote.changePct - benchmark
                        HStack(alignment: .top, spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(quote.name)
                                        .font(.system(size: 12, weight: .semibold))
                                    Text(String(format: "%+.2f%%", quote.changePct))
                                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                        .foregroundColor(changeColor(quote.changePct))
                                    Text(String(format: "相对%+.2f", relative))
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundColor(changeColor(relative))
                                }
                                Text(watchlistDiagnosis(quote: quote, benchmark: benchmark))
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .lineLimit(2)
                            }
                            Spacer()
                            CompactMetric(title: "量比", value: String(format: "%.2f", quote.volumeRatio), tint: quote.volumeRatio >= 1.5 ? .orange : .gray)
                                .frame(width: 82)
                        }
                        .padding(8)
                        .background(changeColor(relative).opacity(0.06))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var watchlistSectorLinkPanel: some View {
        AnalysisPanel(title: "自选板块联动") {
            VStack(spacing: 8) {
                if state.quotes.isEmpty {
                    EmptyAnalysisRow(text: "自选行情加载中")
                } else {
                    ForEach(state.quotes.prefix(10)) { quote in
                        let linked = linkedSectors(for: quote)
                        HStack(alignment: .top, spacing: 8) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(quote.name)
                                    .font(.system(size: 12, weight: .semibold))
                                if linked.isEmpty {
                                    Text("暂未匹配到强势板块，按个股相对表现观察。")
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                } else {
                                    Text(linked.prefix(3).map { "\($0.name) \(String(format: "%+.2f%%", $0.changePct))" }.joined(separator: " / "))
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                        .lineLimit(2)
                                }
                            }
                            Spacer()
                            Text(linked.isEmpty ? "独立" : "联动")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(linked.isEmpty ? .orange : .red)
                        }
                        .padding(8)
                        .background((linked.isEmpty ? Color.orange : Color.red).opacity(0.06))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var newsPanel: some View {
        AnalysisPanel(title: "新闻 / 事件") {
            VStack(spacing: 8) {
                if analysis.news.isEmpty {
                    EmptyAnalysisRow(text: "新闻数据暂不可用")
                } else {
                    ForEach(analysis.news.prefix(12)) { item in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.title)
                                .font(.system(size: 12, weight: .medium))
                                .lineLimit(2)
                            HStack {
                                Text(item.source)
                                if !item.date.isEmpty {
                                    Text(item.date)
                                }
                                Spacer()
                            }
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var newsRadarPanel: some View {
        AnalysisPanel(title: "资讯雷达") {
            VStack(alignment: .leading, spacing: 10) {
                if analysis.newsRadar.isEmpty {
                    EmptyAnalysisRow(text: "资讯雷达暂无分类数据")
                } else {
                    ForEach(analysis.newsRadar.prefix(10)) { group in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(group.name)
                                    .font(.system(size: 12, weight: .semibold))
                                Spacer()
                                Text("\(group.items.count)条")
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundColor(.secondary)
                            }
                            ForEach(group.items.prefix(4)) { item in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                        .font(.system(size: 11, weight: .medium))
                                        .lineLimit(2)
                                    HStack {
                                        Text(item.source)
                                        if !item.date.isEmpty { Text(item.date) }
                                        Spacer()
                                    }
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .padding(9)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var riskRadarPanel: some View {
        AnalysisPanel(title: "风险雷达") {
            VStack(spacing: 8) {
                ForEach(analysis.riskRadar) { signal in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(signalColor(signal.level))
                            .frame(width: 8, height: 8)
                            .padding(.top, 5)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(signal.title)
                                .font(.system(size: 12, weight: .semibold))
                            Text(signal.detail)
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }
                        Spacer()
                    }
                    .padding(8)
                    .background(signalColor(signal.level).opacity(0.07))
                    .cornerRadius(6)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var ruleBacktestPanel: some View {
        AnalysisPanel(title: "规则验证") {
            VStack(spacing: 8) {
                if analysis.ruleBacktests.isEmpty {
                    EmptyAnalysisRow(text: "规则验证等待历史样本")
                } else {
                    ForEach(analysis.ruleBacktests) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Text(item.name)
                                    .font(.system(size: 12, weight: .semibold))
                                Spacer()
                                Text("触发 \(item.hitCount)/\(item.sampleCount)")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.secondary)
                            }
                            HStack {
                                CompactMetric(title: "下条温度", value: signedOptional(item.averageNextTemperatureChange), tint: changeColor(item.averageNextTemperatureChange ?? 0))
                                CompactMetric(title: "下条上涨", value: signedOptional(item.averageNextBreadthChange), tint: changeColor(item.averageNextBreadthChange ?? 0))
                                CompactMetric(title: "有效样本", value: "\(item.nextSampleCount)", tint: .blue)
                            }
                            Text(item.description)
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }
                        .padding(8)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var screenPanel: some View {
        AnalysisPanel(title: "规则筛选") {
            VStack(spacing: 8) {
                if analysis.screenCandidates.isEmpty {
                    EmptyAnalysisRow(text: "暂无符合规则的候选")
                } else {
                    ForEach(analysis.screenCandidates.prefix(10)) { stock in
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(stock.name)
                                    .font(.system(size: 12, weight: .semibold))
                                Text(stock.industry.isEmpty ? stock.code : "\(stock.code) · \(stock.industry)")
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text(String(format: "%+.2f%%", stock.changePct))
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundColor(changeColor(stock.changePct))
                            Text(formatAmount(stock.amount))
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(.secondary)
                                .frame(width: 76, alignment: .trailing)
                        }
                        .padding(8)
                        .background(changeColor(stock.changePct).opacity(0.06))
                        .cornerRadius(6)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var stockDetailOverviewPanel: some View {
        AnalysisPanel(title: "个股详情") {
            VStack(spacing: 8) {
                if analysis.stockDetails.isEmpty {
                    EmptyAnalysisRow(text: "个股详情等待数据")
                } else {
                    ForEach(analysis.stockDetails.prefix(10)) { detail in
                        VStack(alignment: .leading, spacing: 7) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(detail.name)
                                        .font(.system(size: 13, weight: .semibold))
                                    Text(detail.industry.isEmpty ? detail.code : "\(detail.code) · \(detail.industry)")
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Text(formatOptionalNumber(detail.latestPrice))
                                    .font(.system(size: 12, design: .monospaced))
                                Text(formatOptionalPct(detail.changePct))
                                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                    .foregroundColor(changeColor(detail.changePct ?? 0))
                            }
                            HStack {
                                CompactMetric(title: "30日", value: formatOptionalPct(detail.thirtyDayChangePct), tint: changeColor(detail.thirtyDayChangePct ?? 0))
                                CompactMetric(title: "成交额", value: formatAmount(detail.amount ?? 0), tint: .blue)
                                CompactMetric(title: "事件", value: "\(detail.eventCount)", tint: .orange)
                                CompactMetric(title: "主力净流", value: formatSignedAmount(detail.mainNetInflow), tint: changeColor(detail.mainNetInflow ?? 0))
                            }
                        }
                        .padding(9)
                        .background(changeColor(detail.changePct ?? 0).opacity(0.055))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var stockDetailHistoryPanel: some View {
        AnalysisPanel(title: "个股历史走势") {
            let details = analysis.stockDetails.filter { !$0.history.isEmpty }
            if details.isEmpty {
                EmptyAnalysisRow(text: "个股历史 K 线暂不可用")
            } else {
                Chart(details.prefix(6)) { detail in
                    ForEach(detail.history.suffix(45)) { point in
                        LineMark(
                            x: .value("日期", point.date),
                            y: .value("收盘", point.close),
                            series: .value("股票", detail.name)
                        )
                        .foregroundStyle(by: .value("股票", detail.name))
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 5)) { _ in
                        AxisValueLabel()
                            .font(.system(size: 9))
                    }
                }
                .frame(height: 180)
            }
        }
    }

    private var stockTechnicalPanel: some View {
        AnalysisPanel(title: "个股趋势 / 波动") {
            VStack(spacing: 8) {
                if analysis.stockTechnicalMetrics.isEmpty {
                    EmptyAnalysisRow(text: "个股趋势指标等待历史 K 线")
                } else {
                    ForEach(analysis.stockTechnicalMetrics.prefix(10)) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(item.name)
                                    .font(.system(size: 12, weight: .semibold))
                                Text(item.trendLabel)
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(formatOptionalPct(item.change30d))
                                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                    .foregroundColor(changeColor(item.change30d ?? 0))
                            }
                            HStack {
                                CompactMetric(title: "日波动", value: formatOptionalPct(item.volatility), tint: .orange)
                                CompactMetric(title: "最大回撤", value: formatOptionalPct(item.maxDrawdown), tint: changeColor(item.maxDrawdown ?? 0))
                                CompactMetric(title: "均成交额", value: formatAmount(item.averageAmount ?? 0), tint: .blue)
                            }
                        }
                        .padding(8)
                        .background(changeColor(item.change30d ?? 0).opacity(0.055))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var stockEventPanel: some View {
        AnalysisPanel(title: "个股事件") {
            VStack(spacing: 8) {
                let events = analysis.stockDetails.flatMap { detail in
                    (detail.news + detail.announcements + detail.reports + detail.investorQuestions).map { (detail.name, $0) }
                }
                if events.isEmpty {
                    EmptyAnalysisRow(text: "个股新闻、公告、研报暂不可用")
                } else {
                    ForEach(Array(events.prefix(14).enumerated()), id: \.offset) { _, event in
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(event.0) · \(event.1.title)")
                                .font(.system(size: 11, weight: .medium))
                                .lineLimit(2)
                            HStack {
                                Text(event.1.source)
                                if !event.1.date.isEmpty { Text(event.1.date) }
                                Spacer()
                            }
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(6)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var stockCapitalPanel: some View {
        AnalysisPanel(title: "资金 / 筹码") {
            VStack(spacing: 8) {
                if analysis.stockDetails.isEmpty {
                    EmptyAnalysisRow(text: "资金筹码等待数据")
                } else {
                    ForEach(analysis.stockDetails.prefix(10)) { detail in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(detail.name)
                                    .font(.system(size: 12, weight: .semibold))
                                Spacer()
                                Text(formatSignedAmount(detail.mainNetInflow))
                                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                    .foregroundColor(changeColor(detail.mainNetInflow ?? 0))
                            }
                            HStack {
                                CompactMetric(title: "两融", value: formatAmount(detail.marginBalance ?? 0), tint: .blue)
                                CompactMetric(title: "股东户", value: detail.holderCount.map { "\($0)" } ?? "--", tint: .orange)
                                CompactMetric(title: "股息率", value: formatOptionalPct(detail.dividendYield), tint: .purple)
                            }
                            let risk = [detail.dragonTigerReason, detail.lockupDate].compactMap { $0 }.joined(separator: " / ")
                            if !risk.isEmpty {
                                Text(risk)
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        .padding(8)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(6)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var signalReviewPanel: some View {
        AnalysisPanel(title: "历史信号复盘") {
            let records = state.marketHistory.daily.suffix(20)
            if records.isEmpty {
                EmptyAnalysisRow(text: "历史记录不足")
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    let topCounts = Dictionary(grouping: records.flatMap(\.topSectors), by: { $0 }).mapValues(\.count)
                    let leaders = topCounts.sorted { $0.value > $1.value }.prefix(8)
                    HStack {
                        CompactMetric(title: "记录天数", value: "\(records.count)", tint: .blue)
                        CompactMetric(title: "最高温度", value: "\(records.map(\.temperature).max() ?? 0)", tint: .orange)
                        CompactMetric(title: "平均涨停", value: String(format: "%.0f", Double(records.map(\.limitUpCount).reduce(0, +)) / Double(max(records.count, 1))), tint: .red)
                    }
                    ForEach(Array(leaders), id: \.key) { item in
                        HStack {
                            Text(item.key)
                                .font(.system(size: 12, weight: .medium))
                            Spacer()
                            Text("\(item.value)天上榜")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(item.value >= 3 ? .red : .secondary)
                        }
                        .padding(8)
                        .background((item.value >= 3 ? Color.red : Color.primary).opacity(0.05))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var fundamentalsPanel: some View {
        AnalysisPanel(title: "财务 / 估值") {
            VStack(spacing: 8) {
                if analysis.fundamentals.isEmpty {
                    EmptyAnalysisRow(text: "估值数据暂不可用")
                } else {
                    ForEach(analysis.fundamentals) { item in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(item.name)
                                    .font(.system(size: 12, weight: .semibold))
                                Spacer()
                                Text(item.industry.isEmpty ? "--" : item.industry)
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                            }
                            HStack {
                                CompactMetric(title: "PE", value: formatOptionalNumber(item.pe), tint: valuationColor(item.pe, high: 80, low: 20))
                                CompactMetric(title: "PB", value: formatOptionalNumber(item.pb), tint: valuationColor(item.pb, high: 8, low: 2))
                                CompactMetric(title: "PS", value: formatOptionalNumber(item.ps), tint: valuationColor(item.ps, high: 15, low: 3))
                            }
                        }
                        .padding(8)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(6)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var valuationOverviewPanel: some View {
        AnalysisPanel(title: "估值分布") {
            let overview = analysis.valuationOverview
            VStack(alignment: .leading, spacing: 10) {
                if overview.sampleCount == 0 {
                    EmptyAnalysisRow(text: "估值分布等待自选财务数据")
                } else {
                    HStack {
                        CompactMetric(title: "样本", value: "\(overview.sampleCount)", tint: .blue)
                        CompactMetric(title: "状态", value: overview.label, tint: overview.highPECount + overview.highPBCount > 0 ? .orange : .red)
                        CompactMetric(title: "PE均值", value: formatOptionalNumber(overview.averagePE), tint: valuationColor(overview.averagePE, high: 80, low: 20))
                        CompactMetric(title: "PB均值", value: formatOptionalNumber(overview.averagePB), tint: valuationColor(overview.averagePB, high: 8, low: 2))
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                        CompactMetric(title: "低PE", value: "\(overview.lowPECount)", tint: .red)
                        CompactMetric(title: "高PE", value: "\(overview.highPECount)", tint: .green)
                        CompactMetric(title: "低PB", value: "\(overview.lowPBCount)", tint: .red)
                        CompactMetric(title: "增长为正", value: "\(overview.growthPositiveCount)", tint: .blue)
                    }
                    Text("该面板只做自选样本的估值分布统计，不代表合理估值或买卖判断。")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    private var researchSummaryPanel: some View {
        AnalysisPanel(title: "自选研究摘要") {
            VStack(spacing: 8) {
                if analysis.researchSummaries.isEmpty {
                    EmptyAnalysisRow(text: "研究摘要等待数据")
                } else {
                    ForEach(analysis.researchSummaries) { item in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(item.summary)
                                .font(.system(size: 12, weight: .medium))
                                .fixedSize(horizontal: false, vertical: true)
                            Text("看点: \(item.positives.joined(separator: " / "))")
                                .font(.system(size: 10))
                                .foregroundColor(.red)
                            Text("风险: \(item.risks.joined(separator: " / "))")
                                .font(.system(size: 10))
                                .foregroundColor(.green)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(6)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var turnoverHistoryPanel: some View {
        AnalysisPanel(title: "成交额历史") {
            VStack(alignment: .leading, spacing: 10) {
                if analysis.volume.amountHistory.isEmpty {
                    EmptyAnalysisRow(text: "历史成交额暂不可用")
                } else {
                    Chart(analysis.volume.amountHistory.suffix(20)) { point in
                        BarMark(
                            x: .value("日期", point.date),
                            y: .value("成交额", point.amount / 100_000_000)
                        )
                        .foregroundStyle(Color.blue.opacity(point.amount >= (analysis.volume.averageVolume5d ?? 0) ? 0.75 : 0.38))
                    }
                    .chartXAxis {
                        AxisMarks(values: .automatic(desiredCount: 5)) { _ in
                            AxisValueLabel()
                                .font(.system(size: 9))
                        }
                    }
                    .chartYAxis {
                        AxisMarks(values: .automatic(desiredCount: 4)) { value in
                            AxisValueLabel {
                                if let yi = value.as(Double.self) {
                                    Text(String(format: "%.0f亿", yi))
                                        .font(.system(size: 9))
                                }
                            }
                        }
                    }
                    .frame(height: 150)

                    HStack {
                        CompactMetric(title: "今日", value: formatAmount(analysis.volume.totalAmount), tint: .blue)
                        CompactMetric(title: "5日均额", value: formatAverageAmount(analysis.volume.averageAmount5d), tint: .orange)
                        CompactMetric(title: "较昨", value: formatOptionalPct(analysis.volume.amountChangePct), tint: .purple)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var intradayTimelinePanel: some View {
        AnalysisPanel(title: "盘中时间轴") {
            let snapshots = state.marketHistory.intraday
            VStack(alignment: .leading, spacing: 10) {
                if snapshots.count < 2 {
                    EmptyAnalysisRow(text: "盘中快照积累中")
                } else {
                    Chart(snapshots.suffix(80)) { snapshot in
                        LineMark(
                            x: .value("时间", snapshot.timestamp),
                            y: .value("市场温度", snapshot.temperature)
                        )
                        .foregroundStyle(Color.orange)
                        LineMark(
                            x: .value("时间", snapshot.timestamp),
                            y: .value("上涨占比", breadthRatio(snapshot) * 100)
                        )
                        .foregroundStyle(Color.red.opacity(0.75))
                    }
                    .chartYAxis {
                        AxisMarks(values: .automatic(desiredCount: 4)) { value in
                            AxisValueLabel {
                                if let yi = value.as(Double.self) {
                                    Text(String(format: "%.0f", yi))
                                        .font(.system(size: 9))
                                }
                            }
                        }
                    }
                    .frame(height: 150)

                    HStack {
                        if let first = snapshots.first, let last = snapshots.last {
                            CompactMetric(title: "温度变化", value: signedInt(last.temperature - first.temperature), tint: last.temperature >= first.temperature ? .red : .green)
                            CompactMetric(title: "上涨变化", value: signedInt(last.advancers - first.advancers), tint: last.advancers >= first.advancers ? .red : .green)
                            CompactMetric(title: "成交额", value: formatAmount(last.totalAmount), tint: .blue)
                            CompactMetric(title: "快照数", value: "\(snapshots.count)", tint: .gray)
                        }
                    }
                }
            }
        }
    }

    private var sectorRotationPanel: some View {
        AnalysisPanel(title: "板块轮动") {
            VStack(alignment: .leading, spacing: 10) {
                let sectors = analysis.industrySectors
                if sectors.isEmpty {
                    EmptyAnalysisRow(text: "板块轮动数据暂不可用")
                } else {
                    rotationList(title: "今日", sectors: sectors.sorted { $0.changePct > $1.changePct }, value: { String(format: "%+.2f%%", $0.changePct) })
                    rotationList(title: "5日", sectors: sectors.compactMap { $0.fiveDayChangePct == nil ? nil : $0 }.sorted { ($0.fiveDayChangePct ?? 0) > ($1.fiveDayChangePct ?? 0) }, value: { formatOptionalPct($0.fiveDayChangePct) })
                    rotationList(title: "10日", sectors: sectors.compactMap { $0.tenDayChangePct == nil ? nil : $0 }.sorted { ($0.tenDayChangePct ?? 0) > ($1.tenDayChangePct ?? 0) }, value: { formatOptionalPct($0.tenDayChangePct) })
                    rotationList(title: "5日资金", sectors: sectors.compactMap { $0.fiveDayMainNetInflow == nil ? nil : $0 }.sorted { ($0.fiveDayMainNetInflow ?? 0) > ($1.fiveDayMainNetInflow ?? 0) }, value: { formatAmount($0.fiveDayMainNetInflow ?? 0) })
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var sectorHeatmapPanel: some View {
        AnalysisPanel(title: "板块热力图") {
            let rows = sectorTreemapRows()
            if rows.isEmpty {
                EmptyAnalysisRow(text: "板块热力图等待数据")
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    SectorTreemapView(rows: rows)
                        .frame(height: 320)
                    HStack(spacing: 8) {
                        Text("面积按热度权重，颜色按涨跌和强度。")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("红强绿弱")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
    }

    private var sectorPersistencePanel: some View {
        AnalysisPanel(title: "板块持续性") {
            let names = state.marketHistory.intraday.flatMap(\.topSectors)
            let counts = Dictionary(grouping: names, by: { $0 }).mapValues(\.count)
            let ranked = counts.sorted { $0.value > $1.value }
            if ranked.isEmpty {
                EmptyAnalysisRow(text: "板块持续性等待盘中快照")
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                    ForEach(ranked.prefix(16), id: \.key) { item in
                        let sector = (analysis.industrySectors + analysis.conceptSectors).first { $0.name == item.key }
                        HeatmapTile(
                            title: item.key,
                            value: "\(item.value)次",
                            subvalue: sector.map { String(format: "%+.2f%%", $0.changePct) } ?? "历史",
                            tint: item.value >= 5 ? .red : .orange
                        )
                    }
                }
            }
        }
    }

    private var sectorScorePanel: some View {
        AnalysisPanel(title: "板块强度评分") {
            VStack(spacing: 8) {
                let scores = analysis.sectorStrengthScores
                if scores.isEmpty {
                    EmptyAnalysisRow(text: "板块评分等待数据")
                } else {
                    ForEach(scores.prefix(12)) { score in
                        HStack(spacing: 10) {
                            Text("\(score.score)")
                                .font(.system(size: 18, weight: .bold, design: .monospaced))
                                .foregroundColor(scoreColor(score.score))
                                .frame(width: 42, alignment: .leading)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(score.name)
                                        .font(.system(size: 12, weight: .semibold))
                                    Text(String(format: "%+.2f%%", score.changePct))
                                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                                        .foregroundColor(changeColor(score.changePct))
                                    Text("5日 \(formatOptionalPct(score.fiveDayChangePct))")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundColor(.secondary)
                                    Text(formatSignedAmount(score.mainNetInflow))
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundColor(changeColor(score.mainNetInflow ?? 0))
                                }
                                Text(score.reasons.joined(separator: " / "))
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                        }
                        .padding(8)
                        .background(scoreColor(score.score).opacity(0.07))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var sectorMatrixPanel: some View {
        AnalysisPanel(title: "板块强弱矩阵") {
            VStack(spacing: 8) {
                if analysis.sectorMatrixRows.isEmpty {
                    EmptyAnalysisRow(text: "板块矩阵等待数据")
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                        ForEach(analysis.sectorMatrixRows.prefix(20)) { row in
                            HeatmapTile(
                                title: row.name,
                                value: row.quadrant,
                                subvalue: "\(row.kind) \(row.score)",
                                tint: matrixColor(row.quadrant)
                            )
                        }
                    }
                    VStack(spacing: 6) {
                        ForEach(analysis.sectorMatrixRows.prefix(8)) { row in
                            HStack(spacing: 8) {
                                Text(row.name)
                                    .font(.system(size: 11, weight: .semibold))
                                    .lineLimit(1)
                                Text(row.breadthLabel)
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(formatOptionalPct(row.fiveDayChangePct))
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundColor(changeColor(row.fiveDayChangePct ?? 0))
                                Text(formatSignedAmount(row.mainNetInflow))
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundColor(changeColor(row.mainNetInflow ?? 0))
                            }
                        }
                    }
                    .padding(8)
                    .background(Color.primary.opacity(0.035))
                    .cornerRadius(6)
                }
            }
        }
    }

    private var sectorDetailPanel: some View {
        AnalysisPanel(title: "板块详情") {
            VStack(spacing: 8) {
                if analysis.sectorDetails.isEmpty {
                    EmptyAnalysisRow(text: "板块详情等待数据")
                } else {
                    ForEach(analysis.sectorDetails.prefix(12)) { detail in
                        VStack(alignment: .leading, spacing: 7) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(detail.name)
                                        .font(.system(size: 13, weight: .semibold))
                                    Text("\(detail.kind) · \(detail.breadthLabel)")
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Text(String(format: "%+.2f%%", detail.changePct))
                                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                    .foregroundColor(changeColor(detail.changePct))
                            }
                            HStack {
                                CompactMetric(title: "5日", value: formatOptionalPct(detail.fiveDayChangePct), tint: changeColor(detail.fiveDayChangePct ?? 0))
                                CompactMetric(title: "10日", value: formatOptionalPct(detail.tenDayChangePct), tint: changeColor(detail.tenDayChangePct ?? 0))
                                CompactMetric(title: "成交额", value: formatAmount(detail.amount), tint: .blue)
                                CompactMetric(title: "主力净流", value: formatSignedAmount(detail.mainNetInflow), tint: changeColor(detail.mainNetInflow ?? 0))
                            }
                            HStack {
                                if let leader = detail.leadingStockName, !leader.isEmpty, leader != "-" {
                                    Text("领涨 \(leader) \(formatOptionalPct(detail.leadingStockChangePct))")
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                if let up = detail.advancers, let down = detail.decliners {
                                    Text("涨 \(up) / 跌 \(down)")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding(9)
                        .background(changeColor(detail.changePct).opacity(0.055))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var sectorConstituentPanel: some View {
        AnalysisPanel(title: "板块成分 / 活跃股") {
            VStack(spacing: 8) {
                let rows = analysis.sectorDetails.flatMap { detail in
                    detail.constituents.map { (detail.name, $0) }
                }
                if rows.isEmpty {
                    EmptyAnalysisRow(text: "成分股数据暂不可用，当前仅展示板块聚合指标")
                } else {
                    ForEach(Array(rows.prefix(14).enumerated()), id: \.offset) { _, row in
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(row.1.name)
                                    .font(.system(size: 12, weight: .medium))
                                Text(row.0)
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Text(String(format: "%+.2f%%", row.1.changePct))
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundColor(changeColor(row.1.changePct))
                            Text(formatAmount(row.1.amount))
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(.secondary)
                                .frame(width: 76, alignment: .trailing)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var sectorEventPanel: some View {
        AnalysisPanel(title: "板块事件") {
            VStack(spacing: 8) {
                let events = analysis.sectorDetails.flatMap { detail in
                    detail.news.map { (detail.name, $0) }
                }
                if events.isEmpty {
                    EmptyAnalysisRow(text: "板块新闻关联暂不可用")
                } else {
                    ForEach(Array(events.prefix(12).enumerated()), id: \.offset) { _, event in
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(event.0) · \(event.1.title)")
                                .font(.system(size: 11, weight: .medium))
                                .lineLimit(2)
                            HStack {
                                Text(event.1.source)
                                if !event.1.date.isEmpty { Text(event.1.date) }
                                Spacer()
                            }
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        }
                        .padding(8)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(6)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var sectorRadarPanel: some View {
        AnalysisPanel(title: "板块异动雷达") {
            VStack(spacing: 8) {
                let currentTop = Array(analysis.sectorStrengthScores.prefix(8))
                let previousTop = state.marketHistory.intraday.dropLast().last?.topSectors ?? []
                if currentTop.isEmpty {
                    EmptyAnalysisRow(text: "板块雷达等待数据")
                } else {
                    ForEach(currentTop) { score in
                        let isNew = !previousTop.contains(score.name)
                        HStack(spacing: 8) {
                            Text(isNew ? "新" : "续")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(isNew ? .red : .secondary)
                                .frame(width: 20)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(score.name)
                                    .font(.system(size: 12, weight: .semibold))
                                Text(isNew ? "新进入强势板块列表" : "延续在强势板块列表")
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Text("\(score.score)")
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(scoreColor(score.score))
                            Text(formatOptionalPct(score.fiveDayChangePct))
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(.secondary)
                                .frame(width: 58, alignment: .trailing)
                        }
                        .padding(8)
                        .background((isNew ? Color.red : Color.primary).opacity(0.055))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private func rotationList(title: String, sectors: [SectorQuote], value: @escaping (SectorQuote) -> String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
                Spacer()
            }
            ForEach(sectors.prefix(4)) { sector in
                let text = value(sector)
                HStack(spacing: 8) {
                    Text(sector.name)
                        .font(.system(size: 11, weight: .medium))
                        .lineLimit(1)
                    Spacer()
                    Text(text)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(rotationColor(text))
                }
            }
        }
        .padding(8)
        .background(Color.primary.opacity(0.035))
        .cornerRadius(6)
    }

    private var emotionPanel: some View {
        AnalysisPanel(title: "短线情绪") {
            let emotion = analysis.shortTermEmotion
            VStack(alignment: .leading, spacing: 10) {
                if emotion.isEmpty {
                    EmptyAnalysisRow(text: "涨停池数据暂不可用")
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                        CompactMetric(title: "涨停", value: "\(emotion.limitUpCount)", tint: .red)
                        CompactMetric(title: "炸板", value: "\(emotion.brokenLimitCount)", tint: .orange)
                        CompactMetric(title: "跌停", value: "\(emotion.limitDownCount)", tint: .green)
                        CompactMetric(title: "最高板", value: "\(emotion.maxBoards)", tint: .red)
                        CompactMetric(title: "连板数", value: "\(emotion.consecutiveLimitUpCount)", tint: .red)
                        CompactMetric(title: "封板率", value: formatRate(emotion.sealRate), tint: .blue)
                    }
                    if !emotion.ladder.isEmpty {
                        HStack(spacing: 6) {
                            Text("梯队")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                            ForEach(emotion.ladder) { tier in
                                Text("\(tier.label) \(tier.count)")
                                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 4)
                                    .background(Color.red.opacity(0.08))
                                    .cornerRadius(5)
                            }
                            Spacer()
                        }
                    }
                    HStack {
                        Text("晋级率 \(formatRate(emotion.promotionRate))")
                        Text("炸板率 \(formatRate(emotion.breakRate))")
                        Spacer()
                        if let date = emotion.date {
                            Text(date)
                                .foregroundColor(.secondary)
                        }
                    }
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var portfolioSummaryPanel: some View {
        AnalysisPanel(title: "持仓分析") {
            VStack(spacing: 8) {
                if analysis.portfolioSnapshots.isEmpty {
                    EmptyAnalysisRow(text: "未配置持仓。可在配置文件 positions 中加入 shares / costPrice 后展示。")
                } else {
                    let total = analysis.portfolioSnapshots.map(\.marketValue).reduce(0, +)
                    let profit = analysis.portfolioSnapshots.map(\.profit).reduce(0, +)
                    HStack {
                        CompactMetric(title: "市值", value: formatAmount(total), tint: .blue)
                        CompactMetric(title: "浮盈亏", value: formatSignedAmount(profit), tint: changeColor(profit))
                        CompactMetric(title: "持仓数", value: "\(analysis.portfolioSnapshots.count)", tint: .orange)
                    }
                    ForEach(analysis.portfolioSnapshots) { item in
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.name)
                                    .font(.system(size: 12, weight: .semibold))
                                Text(item.industry.isEmpty ? item.code : "\(item.code) · \(item.industry)")
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Text(String(format: "%.1f%%", item.weightPct))
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(.secondary)
                            Text(formatSignedAmount(item.profit))
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundColor(changeColor(item.profit))
                            Text(formatOptionalPct(item.profitPct))
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(changeColor(item.profitPct ?? 0))
                                .frame(width: 66, alignment: .trailing)
                        }
                        .padding(8)
                        .background(changeColor(item.profit).opacity(0.055))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var portfolioExposurePanel: some View {
        AnalysisPanel(title: "持仓暴露") {
            let grouped = Dictionary(grouping: analysis.portfolioSnapshots, by: { $0.industry.isEmpty ? "未分类" : $0.industry })
            if grouped.isEmpty {
                EmptyAnalysisRow(text: "持仓行业暴露等待配置")
            } else {
                VStack(spacing: 8) {
                    let total = analysis.portfolioSnapshots.map(\.marketValue).reduce(0, +)
                    ForEach(grouped.keys.sorted(), id: \.self) { key in
                        let value = grouped[key]?.map(\.marketValue).reduce(0, +) ?? 0
                        HStack {
                            Text(key)
                                .font(.system(size: 12, weight: .medium))
                            Spacer()
                            Text(formatAmount(value))
                                .font(.system(size: 11, design: .monospaced))
                            Text(total > 0 ? String(format: "%.1f%%", value / total * 100) : "--")
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .frame(width: 64, alignment: .trailing)
                        }
                        .padding(8)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var portfolioRiskPanel: some View {
        AnalysisPanel(title: "持仓风险概览") {
            let risk = analysis.portfolioRiskSummary
            VStack(alignment: .leading, spacing: 10) {
                if risk.totalMarketValue <= 0 {
                    EmptyAnalysisRow(text: "持仓风险概览等待持仓配置")
                } else {
                    HStack {
                        CompactMetric(title: "集中度", value: risk.concentrationLabel, tint: risk.topWeightPct >= 50 ? .orange : .blue)
                        CompactMetric(title: "单票最高", value: String(format: "%.1f%%", risk.topWeightPct), tint: risk.topWeightPct >= 50 ? .orange : .blue)
                        CompactMetric(title: "行业数", value: "\(risk.industryCount)", tint: .purple)
                        CompactMetric(title: "浮亏数", value: "\(risk.negativePositionCount)", tint: risk.negativePositionCount > 0 ? .green : .gray)
                    }
                    Text("最大行业：\(risk.largestIndustry ?? "未分类")，权重 \(String(format: "%.1f%%", risk.largestIndustryWeightPct))。")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    private var localResearchLibraryPanel: some View {
        AnalysisPanel(title: "本地研报 / 资料库") {
            VStack(spacing: 8) {
                if analysis.localResearchDocuments.isEmpty {
                    EmptyAnalysisRow(text: "数据目录 Research 或 Reports 下暂无可索引资料")
                } else {
                    ForEach(analysis.localResearchDocuments.prefix(16)) { doc in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(doc.title)
                                    .font(.system(size: 12, weight: .medium))
                                    .lineLimit(1)
                                Spacer()
                                Text(doc.category)
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                            }
                            HStack {
                                if let linked = doc.linkedName {
                                    Text("关联 \(linked)")
                                } else {
                                    Text("未自动关联")
                                }
                                Spacer()
                                Text(fileSize(doc.size))
                                Text(shortDateString(doc.modifiedAt))
                            }
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        }
                        .padding(8)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var researchCoveragePanel: some View {
        AnalysisPanel(title: "资料覆盖") {
            let coverage = analysis.researchCoverageSummary
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    CompactMetric(title: "状态", value: coverage.label, tint: coverage.linkedDocumentCount > 0 ? .green : .orange)
                    CompactMetric(title: "资料", value: "\(coverage.documentCount)", tint: .blue)
                    CompactMetric(title: "记录", value: "\(coverage.noteCount)", tint: .purple)
                    CompactMetric(title: "已关联", value: "\(coverage.linkedDocumentCount)", tint: .green)
                    CompactMetric(title: "复盘", value: "\(coverage.reportCount)", tint: .orange)
                }
                Text("数据目录：\(coverage.dataPath)")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .textSelection(.enabled)
                Text("把 PDF、Markdown、表格等资料放入 Research；复盘文档会自动进入 Reports。文件名包含自选名称时会自动关联。")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var researchNotesPanel: some View {
        AnalysisPanel(title: "研究记录") {
            VStack(spacing: 8) {
                if analysis.researchNotes.isEmpty {
                    EmptyAnalysisRow(text: "暂无研究记录")
                } else {
                    ForEach(analysis.researchNotes.prefix(12)) { note in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(note.title)
                                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                                    .lineLimit(1)
                                Spacer()
                                Text(shortDateString(note.modifiedAt))
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundColor(.secondary)
                            }
                            if !note.preview.isEmpty {
                                Text(note.preview)
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                                    .lineLimit(2)
                            }
                        }
                        .padding(8)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var macroIndicatorPanel: some View {
        AnalysisPanel(title: "宏观 / 跨市场") {
            VStack(spacing: 8) {
                if analysis.macroIndicators.isEmpty {
                    EmptyAnalysisRow(text: "宏观和跨市场指标暂不可用")
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                        ForEach(analysis.macroIndicators.prefix(18)) { item in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(item.name)
                                        .font(.system(size: 12, weight: .semibold))
                                        .lineLimit(1)
                                    Spacer()
                                }
                                Text(item.value)
                                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                                HStack {
                                    Text(formatOptionalPct(item.changePct))
                                        .foregroundColor(changeColor(item.changePct ?? 0))
                                    Spacer()
                                    Text(item.source)
                                        .lineLimit(1)
                                }
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                            }
                            .padding(9)
                            .background(changeColor(item.changePct ?? 0).opacity(0.055))
                            .cornerRadius(6)
                        }
                    }
                }
            }
        }
    }

    private var limitUpStocksPanel: some View {
        AnalysisPanel(title: "连板股榜单") {
            VStack(spacing: 7) {
                if analysis.shortTermEmotion.consecutiveStocks.isEmpty {
                    EmptyAnalysisRow(text: "今日无 2 板以上连板股")
                } else {
                    ForEach(analysis.shortTermEmotion.consecutiveStocks.prefix(10)) { stock in
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(stock.name)
                                    .font(.system(size: 12, weight: .medium))
                                    .lineLimit(1)
                                Text(stock.industry.isEmpty ? stock.code : "\(stock.code) · \(stock.industry)")
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text("\(stock.boards)板")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundColor(.red)
                                .frame(width: 40, alignment: .trailing)
                            Text(formatAmount(stock.amount ?? 0))
                                .font(.system(size: 11, design: .monospaced))
                                .frame(width: 78, alignment: .trailing)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func sectorPanel(title: String, sectors: [SectorQuote]) -> some View {
        AnalysisPanel(title: title) {
            VStack(spacing: 7) {
                if sectors.isEmpty {
                    EmptyAnalysisRow(text: "\(title)数据暂不可用")
                } else {
                    ForEach(sectors.prefix(10)) { sector in
                        HStack(spacing: 8) {
                            Text(sector.name)
                                .font(.system(size: 12, weight: .medium))
                                .lineLimit(1)
                            Text(String(format: "%+.2f%%", sector.changePct))
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundColor(changeColor(sector.changePct))
                                .frame(width: 64, alignment: .trailing)
                            Text(formatAmount(sector.amount))
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(.secondary)
                                .frame(width: 74, alignment: .trailing)
                            Spacer()
                            if let leader = sector.leadingStockName, !leader.isEmpty, leader != "-" {
                                Text(leader)
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                                    .frame(width: 70, alignment: .trailing)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var turnoverPanel: some View {
        AnalysisPanel(title: "成交额 TOP") {
            VStack(spacing: 7) {
                if analysis.turnoverTop.isEmpty {
                    EmptyAnalysisRow(text: "成交额榜暂不可用")
                } else {
                    ForEach(Array(analysis.turnoverTop.prefix(12).enumerated()), id: \.element.id) { offset, stock in
                        HStack(spacing: 8) {
                            Text("\(offset + 1)")
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundColor(.secondary)
                                .frame(width: 18, alignment: .trailing)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(stock.name)
                                    .font(.system(size: 12, weight: .medium))
                                    .lineLimit(1)
                                Text(stock.industry.isEmpty ? stock.code : "\(stock.code) · \(stock.industry)")
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text(String(format: "%+.2f%%", stock.changePct))
                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                .foregroundColor(changeColor(stock.changePct))
                                .frame(width: 66, alignment: .trailing)
                            Text(formatAmount(stock.amount))
                                .font(.system(size: 12, design: .monospaced))
                                .frame(width: 82, alignment: .trailing)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var sectorFundFlowPanel: some View {
        AnalysisPanel(title: "板块资金流") {
            HStack(alignment: .top, spacing: 12) {
                fundFlowColumn(
                    title: "流入 Top",
                    sectors: analysis.industrySectors
                        .compactMap { $0.mainNetInflow == nil ? nil : $0 }
                        .sorted { ($0.mainNetInflow ?? 0) > ($1.mainNetInflow ?? 0) },
                    tint: .red
                )
                fundFlowColumn(
                    title: "流出 Top",
                    sectors: analysis.industrySectors
                        .compactMap { $0.mainNetInflow == nil ? nil : $0 }
                        .sorted { ($0.mainNetInflow ?? 0) < ($1.mainNetInflow ?? 0) },
                    tint: .green
                )
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func fundFlowColumn(title: String, sectors: [SectorQuote], tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(tint)
            if sectors.isEmpty {
                EmptyAnalysisRow(text: "资金数据暂不可用")
            } else {
                ForEach(sectors.prefix(6)) { sector in
                    HStack(spacing: 6) {
                        Text(sector.name)
                            .font(.system(size: 11, weight: .medium))
                            .lineLimit(1)
                        Spacer()
                        Text(formatSignedAmount(sector.mainNetInflow))
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(changeColor(sector.mainNetInflow ?? 0))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(tint.opacity(0.06))
        .cornerRadius(6)
    }

    private var sourcePanel: some View {
        AnalysisPanel(title: "数据源状态") {
            VStack(spacing: 8) {
                ForEach(analysis.sourceStatuses) { status in
                    HStack {
                        Circle()
                            .fill(sourceColor(status.state))
                            .frame(width: 7, height: 7)
                        Text(status.name)
                            .font(.system(size: 12, weight: .medium))
                        Text(status.state.rawValue)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(sourceColor(status.state))
                        Spacer()
                        Text(status.detail)
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var sourceHealthPanel: some View {
        AnalysisPanel(title: "数据源健康") {
            let grouped = Dictionary(grouping: state.marketHistory.sourceHealth, by: \.sourceId)
            if grouped.isEmpty {
                EmptyAnalysisRow(text: "数据源健康记录积累中")
            } else {
                VStack(spacing: 8) {
                    ForEach(grouped.keys.sorted(), id: \.self) { key in
                        if let records = grouped[key], let latest = records.last {
                            let success = records.filter { $0.state == SourceState.ok.rawValue }.count
                            let rate = records.isEmpty ? 0 : Double(success) / Double(records.count) * 100
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(latest.name)
                                        .font(.system(size: 12, weight: .semibold))
                                    Text(latest.detail)
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Text(String(format: "%.0f%%", rate))
                                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                    .foregroundColor(rate >= 80 ? .green : (rate >= 50 ? .orange : .red))
                                Text(latest.state)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(latest.state == SourceState.ok.rawValue ? .green : .orange)
                            }
                            .padding(8)
                            .background(Color.primary.opacity(0.035))
                            .cornerRadius(6)
                        }
                    }
                }
            }
        }
    }

    private var dataReliabilityPanel: some View {
        AnalysisPanel(title: "数据质量检查") {
            VStack(alignment: .leading, spacing: 8) {
                DataQualityRow(
                    title: "成交额",
                    value: analysis.volume.totalAmount > 0 ? formatAmount(analysis.volume.totalAmount) : "缺失",
                    detail: analysis.volume.amountHistory.isEmpty ? "历史成交额不可用，当前值仍可来自指数行情。" : "已加载 \(analysis.volume.amountHistory.count) 条历史成交额。",
                    state: analysis.volume.totalAmount > 0 ? .ok : .failed
                )
                DataQualityRow(
                    title: "涨跌家数",
                    value: "\(analysis.breadth.advancers + analysis.breadth.decliners + analysis.breadth.unchanged)",
                    detail: analysis.breadth.total >= 4500 ? "覆盖样本接近全 A，适合判断市场宽度。" : "样本偏少，可能处于数据源降级状态。",
                    state: analysis.breadth.total >= 4500 ? .ok : .partial
                )
                DataQualityRow(
                    title: "板块榜单",
                    value: "\(analysis.industrySectors.count + analysis.conceptSectors.count)",
                    detail: "行业 \(analysis.industrySectors.count)，概念 \(analysis.conceptSectors.count)。",
                    state: analysis.industrySectors.isEmpty && analysis.conceptSectors.isEmpty ? .failed : .ok
                )
                DataQualityRow(
                    title: "涨跌停",
                    value: "\(analysis.shortTermEmotion.limitUpCount)/\(analysis.shortTermEmotion.limitDownCount)",
                    detail: analysis.shortTermEmotion.isEmpty ? "涨跌停池暂不可用。" : "已加载短线情绪与连板梯队。",
                    state: analysis.shortTermEmotion.isEmpty ? .partial : .ok
                )
            }
        }
    }

    private var exportReviewPanel: some View {
        AnalysisPanel(title: "复盘文档") {
            VStack(alignment: .leading, spacing: 8) {
                Button("生成 Markdown 复盘") {
                    state.exportMarketReview()
                }
                .buttonStyle(.borderedProminent)

                if let path = state.lastReviewExportPath {
                    Text(path)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .textSelection(.enabled)
                } else {
                    Text("保存到 \(AppStoragePaths.reportsDirectory.path)")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    private var reviewIndexPanel: some View {
        AnalysisPanel(title: "复盘索引") {
            VStack(spacing: 8) {
                let files = reviewFiles()
                if files.isEmpty {
                    EmptyAnalysisRow(text: "暂无复盘文件")
                } else {
                    ForEach(files.prefix(12), id: \.path) { url in
                        HStack {
                            Text(url.lastPathComponent)
                                .font(.system(size: 12, weight: .medium, design: .monospaced))
                            Spacer()
                            Text(fileSizeText(url))
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                        .padding(8)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var alertHistoryPanel: some View {
        AnalysisPanel(title: "提醒记录") {
            VStack(spacing: 8) {
                let alerts = state.marketHistory.alerts.reversed()
                if alerts.isEmpty {
                    EmptyAnalysisRow(text: "暂无提醒记录")
                } else {
                    ForEach(Array(alerts.prefix(12))) { alert in
                        HStack(alignment: .top, spacing: 8) {
                            Circle()
                                .fill(alertLevelColor(alert.level))
                                .frame(width: 8, height: 8)
                                .padding(.top, 5)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text(alert.title)
                                        .font(.system(size: 12, weight: .semibold))
                                    Spacer()
                                    Text(shortTimeString(alert.timestamp))
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundColor(.secondary)
                                }
                                Text(alert.detail)
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .lineLimit(2)
                            }
                        }
                        .padding(8)
                        .background(alertLevelColor(alert.level).opacity(0.07))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var dailyReviewPanel: some View {
        AnalysisPanel(title: "复盘模式") {
            VStack(alignment: .leading, spacing: 10) {
                if state.marketHistory.daily.isEmpty {
                    EmptyAnalysisRow(text: "每日复盘等待收盘数据积累")
                } else {
                    let records = state.marketHistory.daily.suffix(10)
                    Chart(records) { record in
                        BarMark(
                            x: .value("日期", record.date),
                            y: .value("成交额", record.totalAmount / 100_000_000)
                        )
                        .foregroundStyle(Color.blue.opacity(0.55))
                        LineMark(
                            x: .value("日期", record.date),
                            y: .value("温度", Double(record.temperature) * 100)
                        )
                        .foregroundStyle(Color.orange)
                    }
                    .frame(height: 150)

                    if let latest = state.marketHistory.daily.last {
                        Text(dailyReviewText(latest))
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(8)
                            .background(Color.primary.opacity(0.035))
                            .cornerRadius(6)
                    }
                }
            }
        }
    }

    private var disclaimer: some View {
        Text("仅展示公开行情与客观榜单/聚合指标，不做涨跌预测、买卖建议或标的推荐。数据源可能分钟级延迟，异常时以状态栏提示为准。")
            .font(.system(size: 11))
            .foregroundColor(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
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

    private var emotionColor: Color {
        switch analysis.shortTermEmotion.speculationLabel {
        case "亢奋", "活跃":
            return .red
        case "低温", "待确认":
            return .green
        default:
            return .orange
        }
    }

    private func changeColor(_ value: Double) -> Color {
        if value > 0 { return .red }
        if value < 0 { return .green }
        return .gray
    }

    private func sourceColor(_ state: SourceState) -> Color {
        switch state {
        case .ok:
            return .green
        case .partial:
            return .orange
        case .failed:
            return .red
        case .waiting:
            return .gray
        }
    }

    private func rotationColor(_ value: String) -> Color {
        if value.hasPrefix("-") { return .green }
        if value == "--" { return .secondary }
        return .red
    }

    private func signalColor(_ level: SignalLevel) -> Color {
        switch level {
        case .positive:
            return .red
        case .neutral:
            return .orange
        case .caution:
            return .green
        }
    }

    private func scoreColor(_ score: Int) -> Color {
        if score >= 75 { return .red }
        if score <= 40 { return .green }
        return .orange
    }

    private func heatmapColor(changePct: Double, score: Int?) -> Color {
        if changePct >= 5 || (score ?? 0) >= 85 { return .red }
        if changePct >= 2 { return .orange }
        if changePct <= -3 { return .green }
        if changePct < 0 { return .green.opacity(0.75) }
        return .blue
    }

    private func matrixColor(_ quadrant: String) -> Color {
        switch quadrant {
        case "强势流入":
            return .red
        case "强势分歧":
            return .orange
        case "弱势流出":
            return .green
        default:
            return .blue
        }
    }

    private func watchlistDiagnosis(quote: StockQuote, benchmark: Double) -> String {
        let relative = quote.changePct - benchmark
        var parts: [String] = []
        if relative >= 1 {
            parts.append("跑赢上证指数")
        } else if relative <= -1 {
            parts.append("跑输上证指数")
        } else {
            parts.append("接近上证指数")
        }
        if quote.volumeRatio >= 2 {
            parts.append("明显放量")
        } else if quote.volumeRatio >= 1.3 {
            parts.append("温和放量")
        } else if quote.volumeRatio > 0 && quote.volumeRatio <= 0.75 {
            parts.append("缩量")
        }
        if quote.changePct >= 5 {
            parts.append("强势波动")
        } else if quote.changePct <= -5 {
            parts.append("跌幅偏大")
        }
        return parts.joined(separator: "，") + "。"
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f.string(from: date)
    }

    private func shortTimeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f.string(from: date)
    }

    private func signedInt(_ value: Int) -> String {
        String(format: "%+d", value)
    }

    private func breadthRatio(_ snapshot: IntradayMarketSnapshot) -> Double {
        let total = snapshot.advancers + snapshot.decliners + snapshot.unchanged
        guard total > 0 else { return 0 }
        return Double(snapshot.advancers) / Double(total)
    }

    private func alertLevelColor(_ level: String) -> Color {
        switch level {
        case "positive":
            return .red
        case "caution":
            return .green
        default:
            return .orange
        }
    }

    private func dailyReviewText(_ record: DailyMarketRecord) -> String {
        let sectors = record.topSectors.isEmpty ? "热点待确认" : record.topSectors.joined(separator: "、")
        return "今日成交额 \(formatAmount(record.totalAmount))，上涨 \(record.advancers) 家、下跌 \(record.decliners) 家，涨停 \(record.limitUpCount) 家、跌停 \(record.limitDownCount) 家，市场温度 \(record.temperature)。强势方向：\(sectors)。"
    }

    private func valuationColor(_ value: Double?, high: Double, low: Double) -> Color {
        guard let value, value > 0 else { return .gray }
        if value <= low { return .red }
        if value >= high { return .green }
        return .orange
    }

    private func reviewFiles() -> [URL] {
        let dir = AppStoragePaths.reportsDirectory
        let files = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey])) ?? []
        return files
            .filter { $0.pathExtension.lowercased() == "md" }
            .sorted {
                let l = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                let r = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                return l > r
            }
    }

    private func fileSizeText(_ url: URL) -> String {
        let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        if size >= 1024 {
            return String(format: "%.1f KB", Double(size) / 1024)
        }
        return "\(size) B"
    }

    private func fileSize(_ size: Int) -> String {
        if size >= 1024 * 1024 {
            return String(format: "%.1f MB", Double(size) / 1024 / 1024)
        }
        if size >= 1024 {
            return String(format: "%.1f KB", Double(size) / 1024)
        }
        return "\(size) B"
    }

    private func shortDateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MM-dd HH:mm"
        return f.string(from: date)
    }

    private func signedOptional(_ value: Double?) -> String {
        guard let value else { return "--" }
        return String(format: "%+.1f", value)
    }

    private func structureText(hotStocks: Int, weakStocks: Int, redRatio: Double) -> String {
        if redRatio >= 0.65 && hotStocks >= weakStocks {
            return "红盘占比较高，成交额榜中强势个股更多，结构偏修复。"
        }
        if redRatio <= 0.35 || weakStocks > hotStocks {
            return "红盘占比偏低或成交额榜弱势个股更多，结构承压。"
        }
        return "市场结构分化，需结合成交额和强势板块持续性观察。"
    }

    private func isETFQuote(_ quote: StockQuote) -> Bool {
        quote.name.uppercased().contains("ETF") || quote.code.contains("510") || quote.code.contains("588") || quote.code.contains("159")
    }

    private func linkedSectors(for quote: StockQuote) -> [SectorQuote] {
        let all = analysis.industrySectors + analysis.conceptSectors
        let rawCode = String(quote.code.dropFirst(2))
        if let industry = analysis.fundamentals.first(where: { $0.code == rawCode || quote.code.hasSuffix($0.code) })?.industry,
           !industry.isEmpty {
            let direct = all.filter { $0.name == industry || $0.name.contains(industry) || industry.contains($0.name) }
            if !direct.isEmpty {
                return direct.sorted { $0.changePct > $1.changePct }
            }
        }
        let candidates = all.filter { sector in
            if let leader = sector.leadingStockName, !leader.isEmpty, quote.name.contains(leader) || leader.contains(quote.name) {
                return true
            }
            return quote.name.contains(sector.name) || sector.name.contains(quote.name)
        }
        if !candidates.isEmpty {
            return candidates.sorted { $0.changePct > $1.changePct }
        }
        if quote.changePct >= 3 {
            return Array(analysis.sectorStrengthScores.prefix(3).compactMap { score in
                all.first { $0.id == score.id }
            })
        }
        return []
    }

    private func sectorTreemapRows() -> [SectorTreemapRow] {
        let sectorMap = Dictionary(uniqueKeysWithValues: (analysis.industrySectors + analysis.conceptSectors).map { ($0.id, $0) })
        let directSectorRows = (analysis.industrySectors + analysis.conceptSectors)
            .sorted {
                if $0.heatScore != $1.heatScore { return $0.heatScore > $1.heatScore }
                return $0.changePct > $1.changePct
            }
            .prefix(48)
            .map { sector in
                let score = analysis.sectorStrengthScores.first { $0.id == sector.id }?.score ?? sector.heatScore
                let subtitleParts = [
                    formatAmount(sector.amount),
                    sector.breadthRatio.map { String(format: "上涨%.0f%%", $0 * 100) },
                    sector.leadingStockName.flatMap { name in
                        guard !name.isEmpty, name != "-" else { return nil }
                        return name
                    }
                ].compactMap { $0 }
                return SectorTreemapRow(
                    id: sector.id,
                    title: sector.name,
                    value: String(format: "%+.2f%%", sector.changePct),
                    subtitle: subtitleParts.prefix(2).joined(separator: " · "),
                    weight: max(1, sector.heatWeight),
                    changePct: sector.changePct,
                    score: score
                )
            }
        if !directSectorRows.isEmpty {
            return directSectorRows
        }

        let scoreRows = analysis.sectorStrengthScores.prefix(36).map { score in
            let sector = sectorMap[score.id]
            let amount = max(sector?.amount ?? 0, 0)
            let weight = amount > 0 ? amount : Double(max(score.score, 1))
            let subtitle: String
            if amount > 0 {
                subtitle = formatAmount(amount)
            } else if let inflow = score.mainNetInflow {
                subtitle = formatSignedAmount(inflow)
            } else {
                subtitle = "评分 \(score.score)"
            }
            return SectorTreemapRow(
                id: score.id,
                title: score.name,
                value: String(format: "%+.2f%%", score.changePct),
                subtitle: subtitle,
                weight: weight,
                changePct: score.changePct,
                score: score.score
            )
        }
        if !scoreRows.isEmpty {
            return scoreRows
        }

        let stocks = analysis.distribution.activeStocks + analysis.distribution.strongStocks + analysis.distribution.weakStocks
        let grouped = Dictionary(grouping: stocks.filter { !$0.industry.isEmpty }, by: \.industry)
        return grouped.map { industry, items in
            let amount = items.map(\.amount).reduce(0, +)
            let avgChange = items.map(\.changePct).reduce(0, +) / Double(max(items.count, 1))
            return SectorTreemapRow(
                id: "industry-\(industry)",
                title: industry,
                value: String(format: "%+.2f%%", avgChange),
                subtitle: "\(items.count)只 · \(formatAmount(amount))",
                weight: max(1, amount),
                changePct: avgChange,
                score: Int(min(99, max(1, 50 + avgChange * 8)))
            )
        }
        .sorted { $0.weight > $1.weight }
        .prefix(36)
        .map { $0 }
    }

    private func usHistorySummary(_ histories: [GlobalMarketHistory]) -> String {
        let sorted = histories.sorted { ($0.changePct30d ?? -999) > ($1.changePct30d ?? -999) }
        guard let leader = sorted.first, let laggard = sorted.last else {
            return "美股历史数据等待补全。"
        }
        let risk = histories.compactMap(\.volatility).max() ?? 0
        return "近 30 日美股指数中，\(leader.name)表现相对更强（\(formatOptionalPct(leader.changePct30d))），\(laggard.name)相对较弱（\(formatOptionalPct(laggard.changePct30d))）。最高日波动约 \(formatOptionalPct(risk))。"
    }
}

private struct AnalysisPanel<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.primary)
            content
        }
        .padding(12)
        .background(Color.primary.opacity(0.045))
        .cornerRadius(8)
    }
}

private struct AnalysisMetricCard: View {
    let title: String
    let value: String
    let note: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
            Text(value)
                .font(.system(size: 18, weight: .semibold, design: .monospaced))
                .foregroundColor(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
            Text(note)
                .font(.system(size: 10))
                .foregroundColor(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(tint.opacity(0.07))
        .cornerRadius(8)
    }
}

private struct CompactMetric: View {
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 10))
                .foregroundColor(.secondary)
            Text(value)
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundColor(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(7)
        .background(tint.opacity(0.07))
        .cornerRadius(6)
    }
}

private struct HeatmapTile: View {
    let title: String
    let value: String
    let subvalue: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 4)
                Text(subvalue)
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .monospaced))
                .foregroundColor(tint)
                .lineLimit(1)
        }
        .frame(minHeight: 58, maxHeight: 58, alignment: .topLeading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(tint.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .stroke(tint.opacity(0.18), lineWidth: 1)
        )
        .cornerRadius(7)
    }
}

private struct SectorTreemapRow: Identifiable {
    let id: String
    let title: String
    let value: String
    let subtitle: String
    let weight: Double
    let changePct: Double
    let score: Int
}

private struct SectorTreemapView: View {
    let rows: [SectorTreemapRow]

    var body: some View {
        GeometryReader { proxy in
            let rects = SectorTreemapLayout.safeLayout(
                rows: rows,
                rect: CGRect(origin: .zero, size: proxy.size)
            )
            ZStack(alignment: .topLeading) {
                ForEach(rects) { item in
                    SectorTreemapTile(row: item.row)
                        .frame(width: item.rect.width, height: item.rect.height)
                        .position(x: item.rect.midX, y: item.rect.midY)
                }
            }
        }
        .background(Color.primary.opacity(0.035))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

private struct SectorTreemapTile: View {
    let row: SectorTreemapRow

    var body: some View {
        let color = tileColor
        GeometryReader { proxy in
            let area = max(0, proxy.size.width) * max(0, proxy.size.height)
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(row.title)
                        .font(.system(size: area >= 9_000 ? 13 : 10, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.62)
                    Spacer(minLength: 0)
                }
                Text(row.value)
                    .font(.system(size: area >= 9_000 ? 17 : 12, weight: .bold, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                if area >= 7_500 {
                    Text(row.subtitle)
                        .font(.system(size: 9, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .foregroundColor(.secondary)
                }
            }
            .padding(area >= 5_000 ? 7 : 5)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(color.opacity(tileOpacity))
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(color.opacity(0.28), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private var tileColor: Color {
        if row.changePct >= 4 || row.score >= 85 { return .red }
        if row.changePct >= 1.5 || row.score >= 70 { return .orange }
        if row.changePct <= -3 { return .green }
        if row.changePct < 0 { return .green.opacity(0.8) }
        return .blue
    }

    private var tileOpacity: Double {
        min(0.24, max(0.08, abs(row.changePct) / 22 + Double(row.score) / 900))
    }
}

private struct SectorTreemapRect: Identifiable {
    let id: String
    let row: SectorTreemapRow
    let rect: CGRect
}

private enum SectorTreemapLayout {
    private static let tileGap: Double = 3
    private static let minimumTileSide: Double = 6

    static func safeLayout(rows: [SectorTreemapRow], rect: CGRect) -> [SectorTreemapRect] {
        let validRows = rows.filter { $0.weight.isFinite && $0.weight > 0 }
        guard rect.isUsable, !validRows.isEmpty else { return [] }

        let treemap = layout(rows: validRows, rect: rect)
        if isValid(rects: treemap, for: validRows) {
            return treemap
        }
        return gridLayout(rows: validRows, rect: rect)
    }

    static func layout(rows: [SectorTreemapRow], rect: CGRect) -> [SectorTreemapRect] {
        let sorted = rows.filter { $0.weight.isFinite && $0.weight > 0 }.sorted { $0.weight > $1.weight }
        guard !sorted.isEmpty, rect.isUsable else { return [] }
        let total = sorted.map(\.weight).reduce(0, +)
        guard total.isFinite, total > 0 else { return [] }
        let area = rect.width * rect.height
        guard area.isFinite, area > 0 else { return [] }
        let scaled = sorted.map { (row: $0, area: max(1, $0.weight / total * area)) }
        let rects = squarify(items: scaled, rect: rect)
        return rects.filter { $0.rect.isUsable }
    }

    private static func squarify(
        items: [(row: SectorTreemapRow, area: Double)],
        rect: CGRect
    ) -> [SectorTreemapRect] {
        var remaining = items.filter { $0.area.isFinite && $0.area > 0 }
        guard rect.isUsable else { return [] }
        var currentRect = rect
        var row: [(row: SectorTreemapRow, area: Double)] = []
        var result: [SectorTreemapRect] = []
        var side = min(currentRect.width, currentRect.height)

        while !remaining.isEmpty, currentRect.isUsable {
            let item = remaining.removeFirst()
            if row.isEmpty || worst(row + [item], side: side) <= worst(row, side: side) {
                row.append(item)
            } else {
                let placed = layoutRow(row, in: currentRect)
                result.append(contentsOf: placed.rects)
                currentRect = placed.remaining
                side = min(currentRect.width, currentRect.height)
                row = [item]
            }
        }
        if !row.isEmpty, currentRect.isUsable {
            result.append(contentsOf: layoutRow(row, in: currentRect).rects)
        }
        return result
    }

    private static func layoutRow(
        _ row: [(row: SectorTreemapRow, area: Double)],
        in rect: CGRect
    ) -> (rects: [SectorTreemapRect], remaining: CGRect) {
        let rowArea = row.map(\.area).reduce(0, +)
        guard rowArea.isFinite, rowArea > 0, rect.isUsable else { return ([], rect) }

        var result: [SectorTreemapRect] = []
        if rect.width >= rect.height {
            let rowHeight = min(rect.height, rowArea / rect.width)
            guard rowHeight.isFinite, rowHeight > 0 else { return ([], rect) }
            var x = rect.minX
            for item in row {
                let width = rowHeight > 0 ? item.area / rowHeight : 0
                if let tile = sanitizedTile(CGRect(x: x, y: rect.minY, width: width, height: rowHeight), within: rect) {
                    result.append(SectorTreemapRect(id: item.row.id, row: item.row, rect: tile))
                }
                x += width
            }
            return (
                result,
                CGRect(x: rect.minX, y: rect.minY + rowHeight, width: rect.width, height: max(0, rect.height - rowHeight))
            )
        } else {
            let rowWidth = min(rect.width, rowArea / rect.height)
            guard rowWidth.isFinite, rowWidth > 0 else { return ([], rect) }
            var y = rect.minY
            for item in row {
                let height = rowWidth > 0 ? item.area / rowWidth : 0
                if let tile = sanitizedTile(CGRect(x: rect.minX, y: y, width: rowWidth, height: height), within: rect) {
                    result.append(SectorTreemapRect(id: item.row.id, row: item.row, rect: tile))
                }
                y += height
            }
            return (
                result,
                CGRect(x: rect.minX + rowWidth, y: rect.minY, width: max(0, rect.width - rowWidth), height: rect.height)
            )
        }
    }

    private static func worst(_ row: [(row: SectorTreemapRow, area: Double)], side: Double) -> Double {
        guard !row.isEmpty, side > 0 else { return .infinity }
        let areas = row.map(\.area)
        let sum = areas.reduce(0, +)
        guard let minArea = areas.min(), let maxArea = areas.max(), minArea > 0, sum > 0 else { return .infinity }
        let sideSquared = side * side
        return max(sideSquared * maxArea / (sum * sum), (sum * sum) / (sideSquared * minArea))
    }

    private static func sanitizedTile(_ rect: CGRect, within bounds: CGRect) -> CGRect? {
        guard rect.isFinite, bounds.isFinite else { return nil }
        let clamped = rect.intersection(bounds)
        guard clamped.isUsable else { return nil }

        let gap = min(tileGap, max(0, min(clamped.width, clamped.height) / 4))
        let inset = clamped.insetBy(dx: gap, dy: gap)
        if inset.isUsable {
            return inset
        }
        return clamped.width >= minimumTileSide && clamped.height >= minimumTileSide ? clamped : nil
    }

    private static func isValid(rects: [SectorTreemapRect], for rows: [SectorTreemapRow]) -> Bool {
        guard !rects.isEmpty else { return false }
        guard rects.allSatisfy({ $0.rect.isUsable && $0.rect.midX.isFinite && $0.rect.midY.isFinite }) else {
            return false
        }
        return rects.count >= min(rows.count, 4)
    }

    private static func gridLayout(rows: [SectorTreemapRow], rect: CGRect) -> [SectorTreemapRect] {
        guard rect.isUsable, !rows.isEmpty else { return [] }
        let columns = max(1, Int(ceil(sqrt(Double(rows.count) * rect.width / max(rect.height, 1)))))
        let rowCount = max(1, Int(ceil(Double(rows.count) / Double(columns))))
        let cellWidth = rect.width / Double(columns)
        let cellHeight = rect.height / Double(rowCount)
        guard cellWidth.isFinite, cellHeight.isFinite, cellWidth > 0, cellHeight > 0 else { return [] }

        return rows.enumerated().compactMap { index, row in
            let column = index % columns
            let gridRow = index / columns
            let cell = CGRect(
                x: rect.minX + Double(column) * cellWidth,
                y: rect.minY + Double(gridRow) * cellHeight,
                width: cellWidth,
                height: cellHeight
            )
            guard let tile = sanitizedTile(cell, within: rect) else { return nil }
            return SectorTreemapRect(id: row.id, row: row, rect: tile)
        }
    }
}

private extension CGRect {
    var isFinite: Bool {
        origin.x.isFinite && origin.y.isFinite && size.width.isFinite && size.height.isFinite
    }

    var isUsable: Bool {
        isFinite && width > 0 && height > 0 && !isNull && !isInfinite
    }
}

private struct InsightLine: View {
    let title: String
    let text: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(tint)
            Text(text)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(9)
        .background(tint.opacity(0.07))
        .cornerRadius(6)
    }
}

private struct DataQualityRow: View {
    let title: String
    let value: String
    let detail: String
    let state: SourceState

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
                .padding(.top, 5)
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(title)
                        .font(.system(size: 12, weight: .semibold))
                    Text(value)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(color)
                }
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            Spacer()
        }
        .padding(8)
        .background(color.opacity(0.07))
        .cornerRadius(6)
    }

    private var color: Color {
        switch state {
        case .ok:
            return .green
        case .partial:
            return .orange
        case .failed:
            return .red
        case .waiting:
            return .gray
        }
    }
}

private struct EmptyAnalysisRow: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundColor(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Color.primary.opacity(0.035))
            .cornerRadius(6)
    }
}

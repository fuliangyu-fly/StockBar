import Foundation

enum ContentPanel: Hashable {
    case watchlist
    case market
}

enum SectorKind: Hashable {
    case industry
    case concept
}

enum SourceState: String {
    case waiting = "等待"
    case ok = "正常"
    case partial = "降级"
    case failed = "失败"
}

enum VolumeLabel: String {
    case unknown = "待确认"
    case light = "缩量"
    case normal = "平量"
    case strong = "放量"
    case veryStrong = "明显放量"
}

struct MarketBreadth {
    let advancers: Int
    let decliners: Int
    let unchanged: Int

    static let empty = MarketBreadth(advancers: 0, decliners: 0, unchanged: 0)

    var total: Int {
        advancers + decliners + unchanged
    }

    var label: String {
        guard total > 0 else { return "等待数据" }
        let upRatio = Double(advancers) / Double(total)
        if upRatio >= 0.68 { return "普涨" }
        if upRatio >= 0.52 { return "偏强" }
        if upRatio >= 0.42 { return "分化" }
        if upRatio >= 0.28 { return "偏弱" }
        return "普跌"
    }
}

struct MarketVolume {
    let totalAmount: Double
    let amountChangePct: Double?
    let currentVolume: Double?
    let previousVolume: Double?
    let averageVolume5d: Double?
    let averageVolume20d: Double?
    let volumeRatio5d: Double?
    let volumeChangePct: Double?
    let amountHistory: [MarketTurnoverPoint]
    let amountRatio5d: Double?
    let averageAmount5d: Double?
    let label: VolumeLabel

    static let empty = MarketVolume(
        totalAmount: 0,
        amountChangePct: nil,
        currentVolume: nil,
        previousVolume: nil,
        averageVolume5d: nil,
        averageVolume20d: nil,
        volumeRatio5d: nil,
        volumeChangePct: nil,
        amountHistory: [],
        amountRatio5d: nil,
        averageAmount5d: nil,
        label: .unknown
    )
}

struct IndexDailyKLine {
    let date: String
    let open: Double
    let close: Double
    let high: Double
    let low: Double
    let volume: Double
    let amount: Double
}

struct MarketTurnoverPoint: Identifiable {
    let date: String
    let amount: Double

    var id: String { date }
}

struct MarketVolumeHistory {
    let currentVolume: Double
    let previousVolume: Double?
    let averageVolume5d: Double?
    let averageVolume20d: Double?
    let currentAmount: Double?
    let previousAmount: Double?
    let averageAmount5d: Double?
    let amountHistory: [MarketTurnoverPoint]

    var volumeRatio5d: Double? {
        guard let averageVolume5d, averageVolume5d > 0 else { return nil }
        return currentVolume / averageVolume5d
    }

    var volumeChangePct: Double? {
        guard let previousVolume, previousVolume > 0 else { return nil }
        return (currentVolume - previousVolume) / previousVolume * 100
    }

    var amountRatio5d: Double? {
        guard let currentAmount, let averageAmount5d, averageAmount5d > 0 else { return nil }
        return currentAmount / averageAmount5d
    }

    var amountChangePct: Double? {
        guard let currentAmount, let previousAmount, previousAmount > 0 else { return nil }
        return (currentAmount - previousAmount) / previousAmount * 100
    }
}

struct MarketBreadthSnapshot {
    let advancers: Int
    let decliners: Int
    let unchanged: Int
}

struct DataSourceStatus: Identifiable {
    let id: String
    let name: String
    let state: SourceState
    let detail: String
    let updatedAt: Date?

    static let waiting = DataSourceStatus(
        id: "waiting",
        name: "数据源",
        state: .waiting,
        detail: "等待刷新",
        updatedAt: nil
    )
}

struct SectorQuote: Identifiable {
    let id: String
    let name: String
    let changePct: Double
    let fiveDayChangePct: Double?
    let tenDayChangePct: Double?
    let amount: Double
    let mainNetInflow: Double?
    let fiveDayMainNetInflow: Double?
    let leadingStockName: String?
    let leadingStockChangePct: Double?
    let advancers: Int?
    let decliners: Int?
    let unchanged: Int?

    var breadthRatio: Double? {
        guard let advancers, let decliners, advancers + decliners > 0 else { return nil }
        return Double(advancers) / Double(advancers + decliners)
    }

    var heatScore: Int {
        let todayScore = max(-10, min(40, changePct * 8))
        let breadthScore = breadthRatio.map { ($0 - 0.5) * 36 } ?? 0
        let leaderScore: Double
        if let leadingStockChangePct {
            leaderScore = max(0, min(18, leadingStockChangePct * 1.8))
        } else {
            leaderScore = 0
        }
        let inflow = mainNetInflow ?? fiveDayMainNetInflow ?? 0
        let fundScore = max(-10, min(12, inflow / 500_000_000))
        let amountScore = min(10, log10(max(amount, 0) / 100_000_000 + 1) * 4)
        let momentumScore = max(-8, min(16, (fiveDayChangePct ?? 0) * 1.4 + (tenDayChangePct ?? 0) * 0.6))
        let raw = 45 + todayScore + breadthScore + leaderScore + fundScore + amountScore + momentumScore
        return min(99, max(1, Int(raw.rounded())))
    }

    var heatWeight: Double {
        let trendBoost = max(0, changePct) * 4
        let breadthBoost = breadthRatio.map { max(0, $0 - 0.5) * 40 } ?? 0
        let leaderBoost = max(0, min(12, leadingStockChangePct ?? 0))
        return Double(max(heatScore, 1)) + trendBoost + breadthBoost + leaderBoost
    }
}

struct TurnoverStock: Identifiable {
    let id: String
    let code: String
    let name: String
    let price: Double
    let changePct: Double
    let amount: Double
    let marketCap: Double?
    let floatMarketCap: Double?
    let industry: String
}

struct MarketDistribution {
    let sampleCount: Int
    let upFivePctCount: Int
    let downFivePctCount: Int
    let upTwoPctCount: Int
    let downTwoPctCount: Int
    let medianChangePct: Double?
    let strongStocks: [TurnoverStock]
    let weakStocks: [TurnoverStock]
    let activeStocks: [TurnoverStock]

    static let empty = MarketDistribution(
        sampleCount: 0,
        upFivePctCount: 0,
        downFivePctCount: 0,
        upTwoPctCount: 0,
        downTwoPctCount: 0,
        medianChangePct: nil,
        strongStocks: [],
        weakStocks: [],
        activeStocks: []
    )
}

struct ETFQuote: Identifiable {
    let id: String
    let code: String
    let name: String
    let price: Double
    let changePct: Double
    let amount: Double
    /// 估算份额变化（万份）：东财 fund_etf_scale_sse / akshare 口径。
    let sharesChangeWan: Double?
    /// 估算净流入金额（元）：价格 × 份额变化。
    let netInflowYuan: Double?
    /// 是否属于重点跟踪宽基（汇金常买的 510300 / 510050 / 159915 / 588000 等）。
    let isKeyBroad: Bool
}

struct USSectorQuote: Identifiable {
    let id: String
    let name: String
    let etfCode: String
    let price: Double
    let changePct: Double
    let amount: Double
    let history: [MarketTurnoverPoint]
    let changePct30d: Double?
    let volatility: Double?
}

struct ResearchItem: Identifiable {
    let id: String
    let title: String
    let source: String
    let date: String
    let url: String?
}

struct StockFundamental: Identifiable {
    let id: String
    let code: String
    let name: String
    let pe: Double?
    let pb: Double?
    let ps: Double?
    let roe: Double?
    let revenueGrowth: Double?
    let profitGrowth: Double?
    let industry: String
}

struct StockResearchSummary: Identifiable {
    let id: String
    let code: String
    let name: String
    let summary: String
    let positives: [String]
    let risks: [String]
}

struct StockHistoryPoint: Identifiable {
    let date: String
    let open: Double?
    let high: Double?
    let low: Double?
    let close: Double
    let volume: Double?
    let changePct: Double?
    let amount: Double?

    var id: String { date }

    init(
        date: String,
        open: Double? = nil,
        high: Double? = nil,
        low: Double? = nil,
        close: Double,
        volume: Double? = nil,
        changePct: Double? = nil,
        amount: Double? = nil
    ) {
        self.date = date
        self.open = open
        self.high = high
        self.low = low
        self.close = close
        self.volume = volume
        self.changePct = changePct
        self.amount = amount
    }
}

struct StockDetailResearch: Identifiable {
    let id: String
    let code: String
    let name: String
    let market: String
    let latestPrice: Double?
    let changePct: Double?
    let volumeRatio: Double?
    let amount: Double?
    let industry: String
    let concepts: [String]
    let history: [StockHistoryPoint]
    let news: [ResearchItem]
    let announcements: [ResearchItem]
    let reports: [ResearchItem]
    let marginBalance: Double?
    let marginChangePct: Double?
    let mainNetInflow: Double?
    let holderCount: Int?
    let dividendYield: Double?
    let dragonTigerReason: String?
    let lockupDate: String?
    let investorQuestions: [ResearchItem]

    var thirtyDayChangePct: Double? {
        guard let first = history.first?.close, let last = history.last?.close, first > 0 else { return nil }
        return (last - first) / first * 100
    }

    var averageAmount: Double? {
        let values = history.compactMap(\.amount).filter { $0 > 0 }
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    var eventCount: Int {
        news.count + announcements.count + reports.count + investorQuestions.count
    }
}

struct SectorDetailResearch: Identifiable {
    let id: String
    let name: String
    let kind: String
    let changePct: Double
    let fiveDayChangePct: Double?
    let tenDayChangePct: Double?
    let amount: Double
    let mainNetInflow: Double?
    let fiveDayMainNetInflow: Double?
    let advancers: Int?
    let decliners: Int?
    let leadingStockName: String?
    let leadingStockChangePct: Double?
    let constituents: [TurnoverStock]
    let news: [ResearchItem]

    var breadthLabel: String {
        guard let advancers, let decliners, advancers + decliners > 0 else { return "待确认" }
        let ratio = Double(advancers) / Double(advancers + decliners)
        if ratio >= 0.65 { return "强扩散" }
        if ratio >= 0.5 { return "温和扩散" }
        if ratio >= 0.35 { return "分化" }
        return "弱扩散"
    }
}

struct NewsRadarGroup: Identifiable {
    let id: String
    let name: String
    let items: [ResearchItem]
}

struct MacroIndicator: Identifiable {
    let id: String
    let name: String
    let value: String
    let changePct: Double?
    let source: String
    let updatedAt: String
}

struct PortfolioPosition: Identifiable, Codable, Equatable {
    var id: String { code }
    var code: String
    var market: String
    var name: String
    var shares: Double
    var costPrice: Double
    var note: String

    init(code: String, market: String, name: String, shares: Double = 0, costPrice: Double = 0, note: String = "") {
        self.code = code
        self.market = market
        self.name = name
        self.shares = shares
        self.costPrice = costPrice
        self.note = note
    }
}

struct PortfolioSnapshot: Identifiable {
    let id: String
    let code: String
    let name: String
    let marketValue: Double
    let costValue: Double
    let profit: Double
    let profitPct: Double?
    let weightPct: Double
    let industry: String
}

struct LocalResearchDocument: Identifiable {
    let id: String
    let title: String
    let path: String
    let category: String
    let modifiedAt: Date
    let size: Int
    let linkedName: String?
}

struct ResearchNoteRecord: Identifiable {
    let id: String
    let title: String
    let path: String
    let modifiedAt: Date
    let preview: String
}

struct RuleBacktestResult: Identifiable {
    let id: String
    let name: String
    let sampleCount: Int
    let hitCount: Int
    let nextSampleCount: Int
    let averageNextTemperatureChange: Double?
    let averageNextBreadthChange: Double?
    let description: String
}

struct ValuationOverview {
    let sampleCount: Int
    let averagePE: Double?
    let averagePB: Double?
    let averagePS: Double?
    let lowPECount: Int
    let highPECount: Int
    let lowPBCount: Int
    let highPBCount: Int
    let growthPositiveCount: Int

    var label: String {
        guard sampleCount > 0 else { return "等待估值数据" }
        if highPECount + highPBCount >= max(2, sampleCount / 2) {
            return "估值偏高"
        }
        if lowPECount + lowPBCount >= max(2, sampleCount / 2) {
            return "估值偏低"
        }
        return "估值分化"
    }
}

struct StockTechnicalMetric: Identifiable {
    let id: String
    let code: String
    let name: String
    let change30d: Double?
    let volatility: Double?
    let maxDrawdown: Double?
    let averageAmount: Double?
    let trendLabel: String
}

struct PortfolioRiskSummary {
    let totalMarketValue: Double
    let topWeightPct: Double
    let largestIndustry: String?
    let largestIndustryWeightPct: Double
    let negativePositionCount: Int
    let industryCount: Int

    var concentrationLabel: String {
        if totalMarketValue <= 0 { return "未配置持仓" }
        if topWeightPct >= 50 || largestIndustryWeightPct >= 65 { return "集中度较高" }
        if topWeightPct >= 30 || largestIndustryWeightPct >= 45 { return "中等集中" }
        return "相对分散"
    }
}

struct SectorMatrixRow: Identifiable {
    let id: String
    let name: String
    let kind: String
    let score: Int
    let changePct: Double
    let fiveDayChangePct: Double?
    let tenDayChangePct: Double?
    let mainNetInflow: Double?
    let breadthLabel: String
    let quadrant: String
}

struct ResearchCoverageSummary {
    let documentCount: Int
    let noteCount: Int
    let linkedDocumentCount: Int
    let reportCount: Int
    let dataPath: String

    var label: String {
        if documentCount == 0 && noteCount == 0 { return "资料待沉淀" }
        if linkedDocumentCount == 0 { return "资料未关联" }
        return "资料已关联"
    }
}

struct GlobalMarketQuote: Identifiable {
    let id: String
    let name: String
    let region: String
    let price: Double?
    let changePct: Double?
}

struct GlobalMarketHistory: Identifiable {
    let id: String
    let name: String
    let region: String
    let points: [MarketTurnoverPoint]
    let changePct30d: Double?
    let volatility: Double?
}

struct LimitUpTier: Identifiable {
    let boards: Int
    let count: Int
    let isPlus: Bool

    var id: String {
        "\(boards)-\(isPlus ? "plus" : "exact")"
    }

    var label: String {
        isPlus ? "\(boards)+" : "\(boards)板"
    }
}

struct LimitUpStock: Identifiable {
    let id: String
    let code: String
    let name: String
    let boards: Int
    let price: Double
    let changePct: Double
    let amount: Double?
    let floatMarketCap: Double?
    let industry: String
}

struct MarketSignal: Identifiable {
    let id: String
    let title: String
    let detail: String
    let level: SignalLevel
}

enum SignalLevel {
    case positive
    case neutral
    case caution
}

struct SectorStrengthScore: Identifiable {
    let id: String
    let name: String
    let score: Int
    let changePct: Double
    let fiveDayChangePct: Double?
    let tenDayChangePct: Double?
    let mainNetInflow: Double?
    let reasons: [String]
}

struct ShortTermEmotion {
    let date: String?
    let limitUpCount: Int
    let limitDownCount: Int
    let brokenLimitCount: Int
    let yesterdayLimitUpCount: Int
    let maxBoards: Int
    let consecutiveLimitUpCount: Int
    let sealRate: Double?
    let breakRate: Double?
    let promotionRate: Double?
    let ladder: [LimitUpTier]
    let consecutiveStocks: [LimitUpStock]

    static let empty = ShortTermEmotion(
        date: nil,
        limitUpCount: 0,
        limitDownCount: 0,
        brokenLimitCount: 0,
        yesterdayLimitUpCount: 0,
        maxBoards: 0,
        consecutiveLimitUpCount: 0,
        sealRate: nil,
        breakRate: nil,
        promotionRate: nil,
        ladder: [],
        consecutiveStocks: []
    )

    var isEmpty: Bool {
        limitUpCount == 0 && limitDownCount == 0 && brokenLimitCount == 0 && yesterdayLimitUpCount == 0
    }

    var speculationLabel: String {
        if limitUpCount >= 100 { return "亢奋" }
        if limitUpCount >= 60 { return "活跃" }
        if limitUpCount >= 30 { return "普通" }
        if limitUpCount > 0 { return "低温" }
        return "待确认"
    }
}

struct MarketAnalysis {
    let summary: String
    let temperature: Int
    let breadth: MarketBreadth
    let volume: MarketVolume
    let industrySectors: [SectorQuote]
    let conceptSectors: [SectorQuote]
    let turnoverTop: [TurnoverStock]
    let distribution: MarketDistribution
    let broadETFs: [ETFQuote]
    let usSectors: [USSectorQuote]
    let news: [ResearchItem]
    let fundamentals: [StockFundamental]
    let researchSummaries: [StockResearchSummary]
    let stockDetails: [StockDetailResearch]
    let sectorDetails: [SectorDetailResearch]
    let newsRadar: [NewsRadarGroup]
    let macroIndicators: [MacroIndicator]
    let portfolioSnapshots: [PortfolioSnapshot]
    let localResearchDocuments: [LocalResearchDocument]
    let researchNotes: [ResearchNoteRecord]
    let ruleBacktests: [RuleBacktestResult]
    let globalHistories: [GlobalMarketHistory]
    let shortTermEmotion: ShortTermEmotion
    let globalMarkets: [GlobalMarketQuote]
    /// 北向资金（沪深港通）分钟级 + 日级快照。
    let crossBorderFlow: CrossBorderFlowSnapshot
    /// 两融余额与净买入概览。
    let marginOverview: MarginOverviewSnapshot
    /// 龙虎榜：上榜个股 + 机构/游资动向。
    let dragonTiger: DragonTigerSnapshot
    /// 国家队信号：十大持有人关键词匹配 + 估算加减仓。
    let nationalTeam: NationalTeamSnapshot
    let sourceStatuses: [DataSourceStatus]
    let updatedAt: Date?

    var marketStateLabel: String {
        let breadthLabel = breadth.label
        let volumeLabel = volume.label.rawValue
        if breadthLabel == "普涨" && (volume.label == .strong || volume.label == .veryStrong) {
            return "放量普涨"
        }
        if breadthLabel == "普跌" && (volume.label == .strong || volume.label == .veryStrong) {
            return "放量下跌"
        }
        if breadthLabel == "普涨" && volume.label == .light {
            return "缩量修复"
        }
        if breadthLabel == "偏弱" && volume.label == .light {
            return "缩量偏弱"
        }
        if shortTermEmotion.limitDownCount >= 20 || shortTermEmotion.breakRate ?? 0 >= 0.35 {
            return "情绪退潮"
        }
        if shortTermEmotion.limitUpCount >= 80 && shortTermEmotion.maxBoards >= 5 {
            return "题材活跃"
        }
        return "\(volumeLabel)\(breadthLabel)"
    }

    var volumeInsight: String {
        guard volume.totalAmount > 0 else { return "成交额等待数据源返回。" }
        var parts: [String] = ["两市成交额 \(formatMarketAmount(volume.totalAmount))"]
        if let ratio = volume.amountRatio5d {
            if ratio >= 1.15 {
                parts.append("高于 5 日均额 \(String(format: "%.2f", ratio)) 倍")
            } else if ratio <= 0.85 {
                parts.append("低于 5 日均额 \(String(format: "%.2f", ratio)) 倍")
            } else {
                parts.append("接近 5 日均额")
            }
        }
        if volume.totalAmount >= 1_000_000_000_000 {
            parts.append("已站上万亿级别")
        }
        return parts.joined(separator: "，") + "。"
    }

    var breadthInsight: String {
        guard breadth.total > 0 else { return "涨跌家数等待数据源返回。" }
        let upRatio = Double(breadth.advancers) / Double(breadth.total)
        let ratioText = String(format: "%.0f%%", upRatio * 100)
        return "全市场 \(breadth.total) 家样本中，上涨 \(breadth.advancers) 家、下跌 \(breadth.decliners) 家，上涨占比 \(ratioText)，市场宽度为\(breadth.label)。"
    }

    var emotionStage: String {
        let emotion = shortTermEmotion
        if emotion.isEmpty { return "短线情绪等待涨跌停数据。" }
        if emotion.limitDownCount >= 30 || (emotion.breakRate ?? 0) >= 0.45 {
            return "退潮"
        }
        if emotion.limitUpCount >= 90 && emotion.maxBoards >= 6 {
            return "高潮"
        }
        if emotion.limitUpCount >= 50 && emotion.maxBoards >= 4 {
            return "修复"
        }
        if emotion.limitUpCount <= 25 && emotion.maxBoards <= 3 {
            return "冰点"
        }
        return "分歧"
    }

    var sectorStrengthScores: [SectorStrengthScore] {
        (industrySectors + conceptSectors)
            .map { sector in
                let five = sector.fiveDayChangePct ?? 0
                let ten = sector.tenDayChangePct ?? 0
                let inflow = sector.mainNetInflow ?? sector.fiveDayMainNetInflow ?? 0
                let breadthScore = sector.breadthRatio.map { ($0 - 0.5) * 30 } ?? 0
                let leaderScore = max(0, min(14, (sector.leadingStockChangePct ?? 0) * 1.4))
                let rawScore = 42
                    + sector.changePct * 7
                    + five * 1.8
                    + ten * 0.9
                    + max(-10, min(12, inflow / 700_000_000))
                    + breadthScore
                    + leaderScore
                let score = min(99, max(1, Int(rawScore.rounded())))
                var reasons: [String] = []
                if sector.changePct >= 2 { reasons.append("今日涨幅靠前") }
                if (sector.breadthRatio ?? 0) >= 0.65 { reasons.append("板块内多数上涨") }
                if (sector.leadingStockChangePct ?? 0) >= 8 { reasons.append("领涨股强势") }
                if five >= 4 { reasons.append("5日延续走强") }
                if ten >= 7 { reasons.append("10日趋势占优") }
                if inflow >= 500_000_000 { reasons.append("资金净流入") }
                if reasons.isEmpty { reasons.append("综合强度一般") }
                return SectorStrengthScore(
                    id: sector.id,
                    name: sector.name,
                    score: score,
                    changePct: sector.changePct,
                    fiveDayChangePct: sector.fiveDayChangePct,
                    tenDayChangePct: sector.tenDayChangePct,
                    mainNetInflow: sector.mainNetInflow ?? sector.fiveDayMainNetInflow,
                    reasons: reasons
                )
            }
            .sorted { $0.score > $1.score }
    }

    var marketSignals: [MarketSignal] {
        var signals: [MarketSignal] = []
        if volume.totalAmount >= 1_000_000_000_000 {
            signals.append(MarketSignal(id: "amount-trillion", title: "成交额破万亿", detail: volumeInsight, level: .positive))
        } else if volume.label == .light {
            signals.append(MarketSignal(id: "amount-light", title: "成交偏低", detail: volumeInsight, level: .caution))
        }
        if breadth.advancers >= 4000 {
            signals.append(MarketSignal(id: "broad-up", title: "普涨修复", detail: breadthInsight, level: .positive))
        }
        if breadth.decliners >= 4000 {
            signals.append(MarketSignal(id: "broad-down", title: "普跌压力", detail: breadthInsight, level: .caution))
        }
        if shortTermEmotion.limitUpCount >= 80 {
            signals.append(MarketSignal(id: "limit-hot", title: "涨停活跃", detail: "涨停 \(shortTermEmotion.limitUpCount) 家，最高 \(shortTermEmotion.maxBoards) 板，短线情绪处于\(emotionStage)。", level: .positive))
        }
        if shortTermEmotion.limitDownCount >= 20 {
            signals.append(MarketSignal(id: "limit-down", title: "跌停偏多", detail: "跌停 \(shortTermEmotion.limitDownCount) 家，需关注亏钱效应扩散。", level: .caution))
        }
        if signals.isEmpty {
            signals.append(MarketSignal(id: "neutral", title: "暂无极端信号", detail: "当前指标未触发成交额、涨跌家数或涨跌停的极端阈值。", level: .neutral))
        }
        return signals
    }

    var riskRadar: [MarketSignal] {
        var risks: [MarketSignal] = []
        if volume.label == .light {
            risks.append(MarketSignal(id: "light-volume", title: "缩量", detail: volumeInsight, level: .caution))
        }
        if breadth.decliners > breadth.advancers {
            risks.append(MarketSignal(id: "weak-breadth", title: "个股弱于指数", detail: breadthInsight, level: .caution))
        }
        if shortTermEmotion.brokenLimitCount >= 30 || (shortTermEmotion.breakRate ?? 0) >= 0.35 {
            risks.append(MarketSignal(id: "break-board", title: "炸板率偏高", detail: "炸板 \(shortTermEmotion.brokenLimitCount) 家，短线分歧加大。", level: .caution))
        }
        if distribution.downFivePctCount > distribution.upFivePctCount {
            risks.append(MarketSignal(id: "distribution-weak", title: "跌幅结构偏弱", detail: "跌超 5% 数量高于涨超 5% 数量。", level: .caution))
        }
        let hotHighValuation = fundamentals.filter { ($0.pe ?? 0) > 80 || ($0.pb ?? 0) > 8 }
        if !hotHighValuation.isEmpty {
            risks.append(MarketSignal(id: "valuation", title: "自选估值偏高", detail: hotHighValuation.prefix(3).map(\.name).joined(separator: "、"), level: .caution))
        }
        if risks.isEmpty {
            risks.append(MarketSignal(id: "risk-neutral", title: "未触发主要风险", detail: "当前规则未发现成交、宽度、情绪或估值的极端风险。", level: .neutral))
        }
        return risks
    }

    var screenCandidates: [TurnoverStock] {
        let sectorNames = Set(sectorStrengthScores.prefix(8).map(\.name))
        return distribution.activeStocks
            .filter { stock in
                stock.changePct >= 2 || sectorNames.contains(stock.industry)
            }
            .sorted {
                if $0.changePct != $1.changePct { return $0.changePct > $1.changePct }
                return $0.amount > $1.amount
            }
    }

    var valuationOverview: ValuationOverview {
        let valid = fundamentals.filter { $0.pe != nil || $0.pb != nil || $0.ps != nil }
        return ValuationOverview(
            sampleCount: valid.count,
            averagePE: average(valid.compactMap(\.pe).filter { $0 > 0 }),
            averagePB: average(valid.compactMap(\.pb).filter { $0 > 0 }),
            averagePS: average(valid.compactMap(\.ps).filter { $0 > 0 }),
            lowPECount: valid.filter { ($0.pe ?? .infinity) > 0 && ($0.pe ?? .infinity) <= 20 }.count,
            highPECount: valid.filter { ($0.pe ?? 0) >= 80 }.count,
            lowPBCount: valid.filter { ($0.pb ?? .infinity) > 0 && ($0.pb ?? .infinity) <= 2 }.count,
            highPBCount: valid.filter { ($0.pb ?? 0) >= 8 }.count,
            growthPositiveCount: valid.filter { ($0.revenueGrowth ?? 0) > 0 || ($0.profitGrowth ?? 0) > 0 }.count
        )
    }

    var stockTechnicalMetrics: [StockTechnicalMetric] {
        stockDetails.map { detail in
            let closes = detail.history.map(\.close)
            let returns = zip(closes.dropFirst(), closes.dropLast()).compactMap { current, previous -> Double? in
                guard previous > 0 else { return nil }
                return (current - previous) / previous * 100
            }
            let change = detail.thirtyDayChangePct
            let volatility = standardDeviation(returns)
            let drawdown = maxDrawdown(closes)
            let label: String
            if let change, change >= 12, (drawdown ?? 0) > -12 {
                label = "趋势较强"
            } else if let change, change <= -12 {
                label = "趋势偏弱"
            } else if let volatility, volatility >= 4 {
                label = "波动偏高"
            } else {
                label = "震荡观察"
            }
            return StockTechnicalMetric(
                id: detail.id,
                code: detail.code,
                name: detail.name,
                change30d: change,
                volatility: volatility,
                maxDrawdown: drawdown,
                averageAmount: detail.averageAmount,
                trendLabel: label
            )
        }
        .sorted {
            ($0.change30d ?? -999) > ($1.change30d ?? -999)
        }
    }

    var portfolioRiskSummary: PortfolioRiskSummary {
        let total = portfolioSnapshots.map(\.marketValue).reduce(0, +)
        let grouped = Dictionary(grouping: portfolioSnapshots, by: { $0.industry.isEmpty ? "未分类" : $0.industry })
        let largest = grouped.map { key, items in
            (key, items.map(\.marketValue).reduce(0, +))
        }
        .sorted { $0.1 > $1.1 }
        .first
        return PortfolioRiskSummary(
            totalMarketValue: total,
            topWeightPct: portfolioSnapshots.map(\.weightPct).max() ?? 0,
            largestIndustry: largest?.0,
            largestIndustryWeightPct: total > 0 ? (largest?.1 ?? 0) / total * 100 : 0,
            negativePositionCount: portfolioSnapshots.filter { $0.profit < 0 }.count,
            industryCount: grouped.count
        )
    }

    var sectorMatrixRows: [SectorMatrixRow] {
        let scoreMap = Dictionary(uniqueKeysWithValues: sectorStrengthScores.map { ($0.id, $0.score) })
        return (industrySectors.map { ("行业", $0) } + conceptSectors.map { ("概念", $0) })
            .prefix(40)
            .map { kind, sector in
                let score = scoreMap[sector.id] ?? 50
                let inflow = sector.mainNetInflow ?? sector.fiveDayMainNetInflow ?? 0
                let breadth: String
                if let up = sector.advancers, let down = sector.decliners, up + down > 0 {
                    let ratio = Double(up) / Double(up + down)
                    breadth = ratio >= 0.6 ? "扩散" : (ratio <= 0.4 ? "收缩" : "分化")
                } else {
                    breadth = "待确认"
                }
                let quadrant: String
                if score >= 70 && inflow >= 0 {
                    quadrant = "强势流入"
                } else if score >= 70 {
                    quadrant = "强势分歧"
                } else if score <= 40 && inflow < 0 {
                    quadrant = "弱势流出"
                } else {
                    quadrant = "轮动观察"
                }
                return SectorMatrixRow(
                    id: "\(kind)-\(sector.id)",
                    name: sector.name,
                    kind: kind,
                    score: score,
                    changePct: sector.changePct,
                    fiveDayChangePct: sector.fiveDayChangePct,
                    tenDayChangePct: sector.tenDayChangePct,
                    mainNetInflow: sector.mainNetInflow ?? sector.fiveDayMainNetInflow,
                    breadthLabel: breadth,
                    quadrant: quadrant
                )
            }
            .sorted { $0.score > $1.score }
    }

    var researchCoverageSummary: ResearchCoverageSummary {
        ResearchCoverageSummary(
            documentCount: localResearchDocuments.count,
            noteCount: researchNotes.count,
            linkedDocumentCount: localResearchDocuments.filter { $0.linkedName != nil }.count,
            reportCount: localResearchDocuments.filter { $0.category == "Reports" }.count,
            dataPath: AppStoragePaths.baseDirectory.path
        )
    }

    var aiStyleBriefing: String {
        let leaders = sectorStrengthScores.prefix(3).map(\.name).joined(separator: "、")
        let leaderText = leaders.isEmpty ? "热点方向仍待确认" : "强势方向集中在 \(leaders)"
        return "\(marketStateLabel)。\(volumeInsight)\(breadthInsight)短线情绪处于\(emotionStage)，涨停 \(shortTermEmotion.limitUpCount) 家、跌停 \(shortTermEmotion.limitDownCount) 家。\(leaderText)。"
    }

    static let empty = MarketAnalysis(
        summary: "等待大盘数据",
        temperature: 50,
        breadth: .empty,
        volume: .empty,
        industrySectors: [],
        conceptSectors: [],
        turnoverTop: [],
        distribution: .empty,
        broadETFs: [],
        usSectors: [],
        news: [],
        fundamentals: [],
        researchSummaries: [],
        stockDetails: [],
        sectorDetails: [],
        newsRadar: [],
        macroIndicators: [],
        portfolioSnapshots: [],
        localResearchDocuments: [],
        researchNotes: [],
        ruleBacktests: [],
        globalHistories: [],
        shortTermEmotion: .empty,
        globalMarkets: [],
        crossBorderFlow: .empty,
        marginOverview: .empty,
        dragonTiger: .empty,
        nationalTeam: .empty,
        sourceStatuses: [.waiting],
        updatedAt: nil
    )

    static func build(
        indexes: [IndexQuote],
        industrySectors: [SectorQuote],
        conceptSectors: [SectorQuote],
        volumeHistory: MarketVolumeHistory?,
        breadthSnapshot: MarketBreadthSnapshot?,
        turnoverTop: [TurnoverStock],
        distribution: MarketDistribution,
        broadETFs: [ETFQuote],
        usSectors: [USSectorQuote],
        news: [ResearchItem],
        fundamentals: [StockFundamental],
        researchSummaries: [StockResearchSummary],
        stockDetails: [StockDetailResearch],
        sectorDetails: [SectorDetailResearch],
        newsRadar: [NewsRadarGroup],
        macroIndicators: [MacroIndicator],
        portfolioSnapshots: [PortfolioSnapshot],
        localResearchDocuments: [LocalResearchDocument],
        researchNotes: [ResearchNoteRecord],
        ruleBacktests: [RuleBacktestResult],
        globalHistories: [GlobalMarketHistory],
        shortTermEmotion: ShortTermEmotion?,
        globalMarkets: [GlobalMarketQuote],
        crossBorderFlow: CrossBorderFlowSnapshot = .empty,
        marginOverview: MarginOverviewSnapshot = .empty,
        dragonTiger: DragonTigerSnapshot = .empty,
        nationalTeam: NationalTeamSnapshot = .empty,
        sourceStatuses: [DataSourceStatus]
    ) -> MarketAnalysis {
        let allSectors = industrySectors + conceptSectors
        let breadth = breadthSnapshot.map {
            MarketBreadth(advancers: $0.advancers, decliners: $0.decliners, unchanged: $0.unchanged)
        } ?? buildBreadth(from: industrySectors)
        let volume = buildVolume(from: industrySectors, indexes: indexes, history: volumeHistory)
        let emotion = shortTermEmotion ?? .empty
        let temperature = buildTemperature(
            indexes: indexes,
            sectors: allSectors,
            breadth: breadth,
            volume: volume,
            emotion: emotion
        )
        let summary = buildSummary(indexes: indexes, sectors: allSectors, breadth: breadth, volume: volume)

        return MarketAnalysis(
            summary: summary,
            temperature: temperature,
            breadth: breadth,
            volume: volume,
            industrySectors: industrySectors,
            conceptSectors: conceptSectors,
            turnoverTop: turnoverTop,
            distribution: distribution,
            broadETFs: broadETFs,
            usSectors: usSectors,
            news: news,
            fundamentals: fundamentals,
            researchSummaries: researchSummaries,
            stockDetails: stockDetails,
            sectorDetails: sectorDetails,
            newsRadar: newsRadar,
            macroIndicators: macroIndicators,
            portfolioSnapshots: portfolioSnapshots,
            localResearchDocuments: localResearchDocuments,
            researchNotes: researchNotes,
            ruleBacktests: ruleBacktests,
            globalHistories: globalHistories,
            shortTermEmotion: emotion,
            globalMarkets: globalMarkets,
            crossBorderFlow: crossBorderFlow,
            marginOverview: marginOverview,
            dragonTiger: dragonTiger,
            nationalTeam: nationalTeam,
            sourceStatuses: sourceStatuses,
            updatedAt: Date()
        )
    }

    private static func buildBreadth(from sectors: [SectorQuote]) -> MarketBreadth {
        let advancers = sectors.compactMap(\.advancers).reduce(0, +)
        let decliners = sectors.compactMap(\.decliners).reduce(0, +)
        let unchanged = sectors.compactMap(\.unchanged).reduce(0, +)
        return MarketBreadth(advancers: advancers, decliners: decliners, unchanged: unchanged)
    }

    private static func buildVolume(from sectors: [SectorQuote], indexes: [IndexQuote], history: MarketVolumeHistory?) -> MarketVolume {
        let shAmount = indexes.first { $0.code == "000001" }?.amount ?? 0
        let szAmount = indexes.first { $0.code == "399001" }?.amount ?? 0
        let indexAmount = shAmount + szAmount
        let sectorAmount = sectors.map(\.amount).reduce(0, +)
        let amount = indexAmount > 0 ? indexAmount : sectorAmount
        let label: VolumeLabel
        if let ratio = history?.volumeRatio5d {
            switch ratio {
            case 1.25...:
                label = .veryStrong
            case 1.08...:
                label = .strong
            case 0.90...:
                label = .normal
            default:
                label = .light
            }
        } else {
            switch amount {
            case 1_200_000_000_000...:
                label = .veryStrong
            case 900_000_000_000...:
                label = .strong
            case 650_000_000_000...:
                label = .normal
            case 1...:
                label = .light
            default:
                label = .unknown
            }
        }

        return MarketVolume(
            totalAmount: amount,
            amountChangePct: history?.amountChangePct,
            currentVolume: history?.currentVolume,
            previousVolume: history?.previousVolume,
            averageVolume5d: history?.averageVolume5d,
            averageVolume20d: history?.averageVolume20d,
            volumeRatio5d: history?.volumeRatio5d,
            volumeChangePct: history?.volumeChangePct,
            amountHistory: history?.amountHistory ?? [],
            amountRatio5d: history?.amountRatio5d,
            averageAmount5d: history?.averageAmount5d,
            label: label
        )
    }

    private static func buildTemperature(
        indexes: [IndexQuote],
        sectors: [SectorQuote],
        breadth: MarketBreadth,
        volume: MarketVolume,
        emotion: ShortTermEmotion
    ) -> Int {
        let indexScore = indexes.isEmpty ? 0 : indexes.map(\.changePct).reduce(0, +) / Double(indexes.count) * 8
        let hotSectorCount = sectors.filter { $0.changePct >= 2 }.count
        let sectorScore = min(Double(hotSectorCount) * 2.5, 18)
        let breadthScore: Double
        if breadth.total > 0 {
            breadthScore = (Double(breadth.advancers) / Double(breadth.total) - 0.5) * 50
        } else {
            breadthScore = 0
        }
        let volumeScore: Double
        switch volume.label {
        case .veryStrong: volumeScore = 8
        case .strong: volumeScore = 5
        case .normal: volumeScore = 1
        case .light: volumeScore = -4
        case .unknown: volumeScore = 0
        }
        let emotionScore: Double
        if emotion.isEmpty {
            emotionScore = 0
        } else {
            let limitScore = min(Double(emotion.limitUpCount) / 10, 10)
            let breakPenalty = (emotion.breakRate ?? 0) * 8
            emotionScore = limitScore - breakPenalty
        }

        return min(99, max(1, Int((50 + indexScore + sectorScore + breadthScore + volumeScore + emotionScore).rounded())))
    }

    private static func buildSummary(
        indexes: [IndexQuote],
        sectors: [SectorQuote],
        breadth: MarketBreadth,
        volume: MarketVolume
    ) -> String {
        let avgIndexChange = indexes.isEmpty ? 0 : indexes.map(\.changePct).reduce(0, +) / Double(indexes.count)
        let leaders = sectors
            .filter { $0.changePct > 0 }
            .sorted { $0.changePct > $1.changePct }
            .prefix(3)
            .map(\.name)

        let direction: String
        if avgIndexChange >= 0.6 {
            direction = "指数偏强"
        } else if avgIndexChange <= -0.6 {
            direction = "指数偏弱"
        } else {
            direction = "指数震荡"
        }

        let topic = leaders.isEmpty ? "热点待确认" : "主线集中在 \(leaders.joined(separator: " / "))"
        return "\(direction)，\(volume.label.rawValue)，\(breadth.label)，\(topic)"
    }
}

private func formatMarketAmount(_ value: Double) -> String {
    if value >= 1_000_000_000_000 {
        return String(format: "%.2f万亿 RMB", value / 1_000_000_000_000)
    }
    if value >= 100_000_000 {
        return String(format: "%.0f亿 RMB", value / 100_000_000)
    }
    return String(format: "%.0f RMB", value)
}

private func average(_ values: [Double]) -> Double? {
    guard !values.isEmpty else { return nil }
    return values.reduce(0, +) / Double(values.count)
}

private func standardDeviation(_ values: [Double]) -> Double? {
    guard values.count >= 2 else { return nil }
    let avg = values.reduce(0, +) / Double(values.count)
    let variance = values.map { pow($0 - avg, 2) }.reduce(0, +) / Double(values.count)
    return sqrt(variance)
}

private func maxDrawdown(_ values: [Double]) -> Double? {
    guard values.count >= 2 else { return nil }
    var peak = values[0]
    var worst = 0.0
    for value in values.dropFirst() {
        peak = max(peak, value)
        guard peak > 0 else { continue }
        worst = min(worst, (value - peak) / peak * 100)
    }
    return worst
}

// MARK: - 北向资金（沪深港通）

struct CrossBorderFlowSnapshot {
    /// 沪股通当日净买入（元）
    let shNetBuy: Double
    /// 深股通当日净买入（元）
    let szNetBuy: Double
    /// 北向合计当日净买入（元）
    let totalNetBuy: Double
    /// 近 5 日北向累计净买入（元）
    let totalNetBuy5d: Double
    /// 沪深 300 当日成交额（元），用于估算参与度
    let top300Turnover: Double
    /// 北向持股占比估算 Top10：code / name / netBuyYuan
    let topHoldings: [(code: String, name: String, netBuyYuan: Double)]
    /// 数据备注，例如 "HKEX 延迟15m" / "分钟级实时"
    let updatedNote: String

    static let empty = CrossBorderFlowSnapshot(
        shNetBuy: 0, szNetBuy: 0, totalNetBuy: 0, totalNetBuy5d: 0,
        top300Turnover: 0, topHoldings: [], updatedNote: "等待北向数据"
    )
}

// MARK: - 两融余额

struct MarginOverviewSnapshot {
    /// 两融余额（元）
    let balance: Double
    /// 当日融资净买入（元）
    let netBuy: Double
    /// 融券余额（元）
    let shortBalance: Double
    /// 融资买入占两市成交比
    let buyToTurnoverRatio: Double
    /// 分板块：沪/深/科创/创业
    let byBoard: [(name: String, balance: Double, netBuy: Double)]
    /// 近 5 日余额变化
    let balanceChange5d: Double
    /// 备注
    let updatedNote: String

    static let empty = MarginOverviewSnapshot(
        balance: 0, netBuy: 0, shortBalance: 0, buyToTurnoverRatio: 0,
        byBoard: [], balanceChange5d: 0, updatedNote: "等待两融数据"
    )
}

// MARK: - 龙虎榜

struct DragonTigerStock: Identifiable, Hashable {
    let id: String
    let code: String
    let name: String
    let changePct: Double
    /// 上榜理由（日涨幅偏离、连续三日、换手率、振幅等）
    let reason: String
    /// 机构席位净买入（元）
    let institutionalNetBuy: Double
    /// 营业部（游资）净买入（元）
    let retailNetBuy: Double
    /// 龙虎榜成交额（元）
    let tigerAmount: Double
    /// 著名游资席位名，可选
    let hotSeats: [String]
}

struct DragonTigerSnapshot {
    let stocks: [DragonTigerStock]
    /// 机构席位总净买入（元）
    let institutionalNetBuy: Double
    /// 游资/营业部总净买入（元）
    let retailNetBuy: Double
    /// 上榜股中涨停数量
    let limitUpCount: Int
    /// 数据日期（东财通常 T+1 或盘后更新）
    let tradeDate: String
    /// 备注
    let updatedNote: String

    static let empty = DragonTigerSnapshot(
        stocks: [], institutionalNetBuy: 0, retailNetBuy: 0,
        limitUpCount: 0, tradeDate: "", updatedNote: "等待龙虎榜数据"
    )
}

// MARK: - 国家队 ETF / 重仓信号

enum NationalTeamHolderKeyword: String, CaseIterable {
    case huijin = "中央汇金"
    case securitiesFinance = "证券金融"
    case socialSecurity = "社保基金"
    case pension = "基本养老"
    case stateCsg = "中国证券"

    var displayName: String { rawValue }
}

struct NationalTeamETFHolder: Identifiable, Hashable {
    let id: String
    let code: String
    let name: String
    /// 匹配到的关键词类别
    let keyword: NationalTeamHolderKeyword
    /// 估算当季持仓变动（万股）
    let positionChangeWan: Double
    /// 估算最新持仓市值（万元）
    let positionValueWan: Double
    /// 估算当季净买入（元），可用于排序
    let estimatedNetBuyYuan: Double
    /// 事件标签：加仓 / 减仓 / 新进 / 退出 / 不变
    let actionLabel: String
    /// 报告期，如 "2026Q2"
    let reportPeriod: String
}

struct NationalTeamSnapshot {
    let keyETFs: [NationalTeamETFHolder]
    /// 当季估算国家队在宽基 ETF 的净买入（元）
    let etfNetBuyEstimate: Double
    /// 信号强度 0-100：由加仓数量、金额、关键词优先级综合
    let signalScore: Int
    /// 综合标签，如"汇金连续 3 季度加仓 300ETF"
    let summary: String
    /// 备注
    let updatedNote: String

    static let empty = NationalTeamSnapshot(
        keyETFs: [], etfNetBuyEstimate: 0, signalScore: 0,
        summary: "等待十大流通股东季报", updatedNote: "等待国家队数据"
    )
}

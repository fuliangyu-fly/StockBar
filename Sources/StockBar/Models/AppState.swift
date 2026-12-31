import Foundation

final class AppState: ObservableObject {
    @Published var quotes: [StockQuote] = []
    @Published var positionQuotes: [StockQuote] = []
    @Published var indexes: [IndexQuote] = []
    @Published var selectedIndex: Int = 0
    @Published var config: AppConfig
    @Published var isMenuVisible: Bool = false
    @Published var errorMessage: String?
    @Published var expandedCodes: Set<String> = []
    @Published var selectedPanel: ContentPanel = .watchlist
    @Published var selectedSectorKind: SectorKind = .industry
    @Published var marketAnalysis: MarketAnalysis = .empty
    @Published var marketHistory: MarketHistoryPayload = MarketHistoryPayload()
    @Published var lastReviewExportPath: String?
    /// 排序策略管理里选中进行编辑的策略
    @Published var editingStrategy: RankingStrategy? = nil
    /// 智能选股候选 + 评分结果（由 UI 层按需刷新）
    @Published var rankedCandidates: [RankedStock] = []

    private let configURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("StockBar")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        configURL = dir.appendingPathComponent("stocks.json")

        config = Self.loadConfig(from: configURL)
        marketHistory = MarketHistoryStore.shared.load()
    }

    var selectedStock: StockConfig? {
        guard selectedIndex >= 0, selectedIndex < config.stocks.count else { return nil }
        return config.stocks[selectedIndex]
    }

    var positionDailyProfit: Double? {
        let values = config.positions.compactMap { dailyProfit(for: $0) }
        guard values.count == config.positions.count else { return nil }
        return values.reduce(0, +)
    }


    func dailyProfit(for position: PortfolioPosition) -> Double? {
        let code = "\(position.market == "sh" ? "sh" : "sz")\(position.code)"
        guard let quote = positionQuotes.first(where: { $0.code == code }),
              quote.price > 0,
              quote.prevClose > 0 else { return nil }
        return (quote.price - quote.prevClose) * position.shares
    }

    var selectedQuote: StockQuote? {
        guard let stock = selectedStock else { return nil }
        return quotes.first { $0.code == stock.tencentCode }
    }

    func addStock(_ stock: StockConfig) {
        var c = config
        c.stocks.append(stock)
        config = c
        saveConfig()
    }

    func removeStock(at index: Int) {
        guard index >= 0, index < config.stocks.count else { return }
        let code = config.stocks[index].tencentCode
        var c = config
        c.stocks.remove(at: index)
        config = c
        var q = quotes
        q.removeAll { $0.code == code }
        quotes = q
        if selectedIndex >= config.stocks.count {
            selectedIndex = max(0, config.stocks.count - 1)
        }
        saveConfig()
    }

    func removeStock(byId id: String) {
        guard let idx = config.stocks.firstIndex(where: { $0.id == id }) else { return }
        removeStock(at: idx)
    }

    func moveStock(from sourceCode: String, to targetCode: String) {
        guard sourceCode != targetCode,
              let sourceIndex = config.stocks.firstIndex(where: { $0.tencentCode == sourceCode }),
              let targetIndex = config.stocks.firstIndex(where: { $0.tencentCode == targetCode }) else { return }

        var c = config
        let movedStock = c.stocks.remove(at: sourceIndex)
        c.stocks.insert(movedStock, at: min(targetIndex, c.stocks.count))
        config = c

        if let quoteIndex = quotes.firstIndex(where: { $0.code == sourceCode }) {
            var reorderedQuotes = quotes
            let movedQuote = reorderedQuotes.remove(at: quoteIndex)
            let destination = reorderedQuotes.firstIndex(where: { $0.code == targetCode }) ?? targetIndex
            reorderedQuotes.insert(movedQuote, at: min(destination, reorderedQuotes.count))
            quotes = reorderedQuotes
        }

        selectedIndex = config.stocks.firstIndex { $0.tencentCode == sourceCode } ?? selectedIndex
        saveConfig()
    }

    func updateConfig(_ block: (inout AppConfig) -> Void) {
        var c = config
        block(&c)
        config = c
        saveConfig()
    }

    func updateDisplayMode(_ mode: DisplayMode) {
        var c = config
        c.displayMode = mode
        config = c
        saveConfig()
    }

    func updatePollInterval(_ interval: Int) {
        var c = config
        c.pollInterval = interval
        config = c
        saveConfig()
    }

    func updateBossKey(_ enabled: Bool) {
        var c = config
        c.bossKeyEnabled = enabled
        config = c
        saveConfig()
    }

    func updateAlertSettings(_ block: (inout AlertSettings) -> Void) {
        var c = config
        block(&c.alerts)
        config = c
        saveConfig()
    }

    func updateDataSourceSettings(_ block: (inout DataSourceSettings) -> Void) {
        var c = config
        block(&c.dataSources)
        config = c
        saveConfig()
    }

    func updateLLMSettings(_ block: (inout LLMSettings) -> Void) {
        var c = config
        block(&c.llm)
        config = c
        saveConfig()
    }

    func addPosition(_ position: PortfolioPosition) {
        var c = config
        if let idx = c.positions.firstIndex(where: { $0.code == position.code && $0.market == position.market }) {
            c.positions[idx] = position
        } else {
            c.positions.append(position)
        }
        config = c
        saveConfig()
    }

    func updatePosition(_ id: String, _ block: (inout PortfolioPosition) -> Void) {
        var c = config
        guard let idx = c.positions.firstIndex(where: { $0.id == id }) else { return }
        block(&c.positions[idx])
        config = c
        saveConfig()
    }

    func removePosition(byId id: String) {
        var c = config
        c.positions.removeAll { $0.id == id }
        config = c
        saveConfig()
    }

    func exportMarketReview() {
        if let url = MarketReviewExporter.export(
            analysis: marketAnalysis,
            history: marketHistory,
            quotes: quotes
        ) {
            lastReviewExportPath = url.path
        }
    }

    func toggleExpanded(_ code: String) {
        var copy = expandedCodes
        if copy.contains(code) {
            copy.remove(code)
        } else {
            copy.insert(code)
        }
        expandedCodes = copy
    }

    func updateSelectedPanel(_ panel: ContentPanel) {
        selectedPanel = panel
    }

    func updateSelectedSectorKind(_ kind: SectorKind) {
        selectedSectorKind = kind
    }

    // MARK: - Ranking Strategies

    var selectedStrategy: RankingStrategy? {
        config.rankingStrategies.first { $0.id == config.selectedStrategyID }
            ?? config.rankingStrategies.first
    }

    func selectStrategy(_ id: String) {
        var c = config
        c.selectedStrategyID = id
        config = c
        saveConfig()
    }

    func setDefaultStrategy(_ id: String) {
        var c = config
        c.rankingStrategies = c.rankingStrategies.map { s in
            var copy = s
            copy.isDefault = (s.id == id)
            return copy
        }
        c.selectedStrategyID = id
        config = c
        saveConfig()
    }

    func upsertStrategy(_ strategy: RankingStrategy) {
        var c = config
        if let idx = c.rankingStrategies.firstIndex(where: { $0.id == strategy.id }) {
            c.rankingStrategies[idx] = strategy
        } else {
            c.rankingStrategies.append(strategy)
        }
        config = c
        saveConfig()
    }

    func removeStrategy(_ id: String) {
        var c = config
        guard c.rankingStrategies.count > 1 else { return }
        c.rankingStrategies.removeAll { $0.id == id }
        if c.selectedStrategyID == id, let first = c.rankingStrategies.first {
            c.selectedStrategyID = first.id
            if !c.rankingStrategies.contains(where: { $0.isDefault }) {
                c.rankingStrategies[c.rankingStrategies.startIndex].isDefault = true
            }
        }
        config = c
        saveConfig()
    }

    func saveConfig() {
        guard let data = try? JSONEncoder().encode(config) else { return }
        try? data.write(to: configURL)
    }

    private static func loadConfig(from url: URL) -> AppConfig {
        if let data = try? Data(contentsOf: url),
           let config = try? JSONDecoder().decode(AppConfig.self, from: data) {
            return config
        }
        // Fallback to bundled resource (works both in SwiftPM and .app bundle)
        let bundledURL: URL?
        if let url = Bundle.module.url(forResource: "stocks", withExtension: "json") {
            bundledURL = url
        } else if let url = Bundle.main.url(forResource: "stocks", withExtension: "json") {
            bundledURL = url
        } else {
            bundledURL = nil
        }
        if let bundled = bundledURL,
           let data = try? Data(contentsOf: bundled),
           let config = try? JSONDecoder().decode(AppConfig.self, from: data) {
            return config
        }
        return AppConfig()
    }
}

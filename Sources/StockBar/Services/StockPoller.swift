import Foundation
import Combine
import UserNotifications

final class StockPoller: ObservableObject {
    private let service = EastMoneyService()
    private let historyStore = MarketHistoryStore.shared
    private var timer: AnyCancellable?
    private var isPolling = false
    private var pendingRefresh = false
    private var recentAlertKeys: Set<String> = []
    private var lastReviewExportAt: Date?

    func start(appState: AppState) {
        stop()
        let interval = TimeInterval(max(1, appState.config.pollInterval))
        print("[StockBar] 开始轮询，间隔 \(interval) 秒")
        timer = Timer.publish(every: interval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self else { return }
                Task { await self.poll(appState: appState) }
            }
        Task { await self.poll(appState: appState) }
    }

    func stop() {
        timer?.cancel()
        timer = nil
    }

    func refreshAllTrends(appState: AppState, forceMarket: Bool = false) {
        Task {
            if isPolling {
                pendingRefresh = true
            } else {
                await poll(appState: appState, forceMarket: forceMarket)
            }
        }
    }

    private func poll(appState: AppState, forceMarket: Bool = false) async {
        guard !isPolling else { return }
        isPolling = true
        defer {
            isPolling = false
            if pendingRefresh {
                pendingRefresh = false
                Task { await poll(appState: appState) }
            }
        }

        let stocks = appState.config.stocks
        let positions = appState.config.positions
        let watchedCodes = Set(stocks.map(\.tencentCode))
        let positionStocks = positions
            .map { StockConfig(code: $0.code, market: $0.market, name: $0.name) }
            .filter { !watchedCodes.contains($0.tencentCode) }
        let quoteStocks = stocks + positionStocks

        // Fetch everything in parallel
        async let freshQuotes = appState.config.dataSources.tencentQuotes ? service.fetchQuotesAndTrends(stocks: quoteStocks) : []
        async let freshIndexes = appState.config.dataSources.tencentQuotes ? service.fetchIndexes() : []

        let quotes: [StockQuote] = await freshQuotes
        let indexes: [IndexQuote] = await freshIndexes
        let marketAnalysis = appState.config.dataSources.eastMoneyMarket || appState.config.dataSources.historicalKLine || appState.config.dataSources.limitPool
            ? await service.fetchMarketAnalysis(
                indexes: indexes,
                stocks: stocks,
                positions: appState.config.positions,
                forceRefresh: forceMarket,
                dataSources: appState.config.dataSources
            )
            : await service.emptyMarketAnalysis(indexes: indexes, reason: "数据源已在设置中关闭")
        let watchlistQuotes = quotes.filter { watchedCodes.contains($0.code) }
        let alerts = buildAlerts(
            quotes: watchlistQuotes,
            indexes: indexes,
            analysis: marketAnalysis,
            settings: appState.config.alerts
        )
        let history = historyStore.record(analysis: marketAnalysis, quotes: watchlistQuotes, alerts: alerts)
        notify(alerts: alerts, settings: appState.config.alerts)
        exportReviewIfNeeded(analysis: marketAnalysis, history: history, quotes: watchlistQuotes)

        print("[StockBar] 行情更新: \(quotes.count) 只股票, \(indexes.count) 个指数, \(marketAnalysis.industrySectors.count) 个行业板块")

        // Merge on main thread, keeping config order
        let orderedCodes = stocks.map(\.tencentCode)
        await MainActor.run {
            let quoteMap = Dictionary(uniqueKeysWithValues: quotes.map { ($0.code, $0) })
            let merged = orderedCodes.compactMap { code -> StockQuote? in
                guard let q = quoteMap[code] else { return nil }
                return q
            }
            appState.quotes = merged
            appState.positionQuotes = positions.compactMap { position in
                let code = "\(position.market == "sh" ? "sh" : "sz")\(position.code)"
                return quoteMap[code]
            }
            appState.indexes = indexes
            appState.marketAnalysis = marketAnalysis
            appState.marketHistory = history
            appState.errorMessage = nil
            NotificationCenter.default.post(name: NSNotification.Name("StockBar.quotesUpdated"), object: nil)
        }
    }

    private func buildAlerts(
        quotes: [StockQuote],
        indexes: [IndexQuote],
        analysis: MarketAnalysis,
        settings: AlertSettings
    ) -> [StockAlertEvent] {
        guard settings.enabled else { return [] }
        let benchmark = indexes.first { $0.code == "000001" }?.changePct ?? 0
        var events: [StockAlertEvent] = []

        func append(key: String, title: String, detail: String, level: String) {
            guard !recentAlertKeys.contains(key) else { return }
            recentAlertKeys.insert(key)
            if recentAlertKeys.count > 200 {
                recentAlertKeys = Set(recentAlertKeys.suffix(100))
            }
            events.append(StockAlertEvent(id: UUID().uuidString, timestamp: Date(), title: title, detail: detail, level: level))
        }

        if analysis.volume.totalAmount >= settings.marketAmountThreshold {
            append(key: "market-amount", title: "成交额触发阈值", detail: analysis.volumeInsight, level: "positive")
        }
        if analysis.breadth.advancers >= settings.advancersThreshold {
            append(key: "advancers", title: "上涨家数触发阈值", detail: analysis.breadthInsight, level: "positive")
        }
        if analysis.breadth.decliners >= settings.declinersThreshold {
            append(key: "decliners", title: "下跌家数触发阈值", detail: analysis.breadthInsight, level: "caution")
        }
        if analysis.shortTermEmotion.limitUpCount >= settings.limitUpThreshold {
            append(key: "limit-up", title: "涨停数量触发阈值", detail: "涨停 \(analysis.shortTermEmotion.limitUpCount) 家，短线阶段 \(analysis.emotionStage)。", level: "positive")
        }
        if analysis.shortTermEmotion.limitDownCount >= settings.limitDownThreshold {
            append(key: "limit-down", title: "跌停数量触发阈值", detail: "跌停 \(analysis.shortTermEmotion.limitDownCount) 家，注意亏钱效应。", level: "caution")
        }

        for quote in quotes {
            if abs(quote.changePct) >= settings.stockChangePctThreshold {
                append(
                    key: "stock-change-\(quote.code)-\(quote.changePct > 0 ? "up" : "down")",
                    title: "\(quote.name) 涨跌幅触发",
                    detail: String(format: "%@ 当前 %+.2f%%", quote.name, quote.changePct),
                    level: quote.changePct >= 0 ? "positive" : "caution"
                )
            }
            let relative = quote.changePct - benchmark
            if abs(relative) >= settings.stockRelativePctThreshold {
                append(
                    key: "stock-relative-\(quote.code)-\(relative > 0 ? "up" : "down")",
                    title: "\(quote.name) 相对大盘异动",
                    detail: String(format: "相对上证 %+.2f 个百分点", relative),
                    level: relative >= 0 ? "positive" : "caution"
                )
            }
            if quote.volumeRatio >= settings.stockVolumeRatioThreshold {
                append(
                    key: "stock-volume-\(quote.code)",
                    title: "\(quote.name) 量比触发",
                    detail: String(format: "量比 %.2f，当前涨跌幅 %+.2f%%", quote.volumeRatio, quote.changePct),
                    level: "neutral"
                )
            }
        }
        return events
    }

    private func notify(alerts: [StockAlertEvent], settings: AlertSettings) {
        guard settings.enabled, settings.systemNotifications, !alerts.isEmpty else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            for alert in alerts.prefix(3) {
                let content = UNMutableNotificationContent()
                content.title = alert.title
                content.body = alert.detail
                content.sound = .default
                let request = UNNotificationRequest(identifier: alert.id, content: content, trigger: nil)
                UNUserNotificationCenter.current().add(request)
            }
        }
    }

    private func exportReviewIfNeeded(
        analysis: MarketAnalysis,
        history: MarketHistoryPayload,
        quotes: [StockQuote]
    ) {
        let now = Date()
        if let lastReviewExportAt, now.timeIntervalSince(lastReviewExportAt) < 300 {
            return
        }
        _ = MarketReviewExporter.export(analysis: analysis, history: history, quotes: quotes)
        lastReviewExportAt = now
    }
}

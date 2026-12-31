import Foundation

actor EastMoneyService {
    private let session: URLSession
    private let searchSession: URLSession
    private let maxRetries = 2
    private let marketCacheTTL: TimeInterval = 300
    private var marketCache: (date: Date, value: MarketAnalysis)?

    init() {
        session = URLSession.shared

        let searchConfig = URLSessionConfiguration.default
        searchConfig.timeoutIntervalForRequest = 8
        searchConfig.httpAdditionalHeaders = [
            "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36",
            "Referer": "https://quote.eastmoney.com/",
        ]
        searchSession = URLSession(configuration: searchConfig)
    }

    private let quoteBase = "https://sqt.gtimg.cn/q="
    private let trendBase = "https://ifzq.gtimg.cn/appstock/app/minute/query"
    private let searchBase = "https://searchapi.eastmoney.com/api/suggest/get"
    private let eastMoneyListBase = "https://push2.eastmoney.com/api/qt/clist/get"
    private let eastMoneyDelayListBase = "https://push2delay.eastmoney.com/api/qt/clist/get"
    private let eastMoneyLimitBase = "https://push2ex.eastmoney.com"
    private let eastMoneyLimitToken = "7eea3edcaed734bea9cbfc24409ed989"

    func fetchMarketAnalysis(
        indexes: [IndexQuote],
        stocks: [StockConfig] = [],
        positions: [PortfolioPosition] = [],
        forceRefresh: Bool = false,
        dataSources: DataSourceSettings = DataSourceSettings()
    ) async -> MarketAnalysis {
        if !forceRefresh, let cache = marketCache, Date().timeIntervalSince(cache.date) < marketCacheTTL {
            return cache.value
        }

        async let industries = dataSources.eastMoneyMarket ? fetchIndustrySectors(allowSinaFallback: dataSources.sinaIndustry) : []
        async let concepts = dataSources.eastMoneyMarket ? fetchSectorRank(kind: .concept) : []
        async let volumeHistory = dataSources.historicalKLine ? fetchMarketVolumeHistory() : nil
        async let breadthSnapshot = dataSources.eastMoneyMarket ? fetchMarketBreadthSnapshot() : nil
        async let turnoverTop = dataSources.eastMoneyMarket ? fetchTurnoverTop() : []
        async let distribution = dataSources.eastMoneyMarket ? fetchMarketDistribution() : MarketDistribution.empty
        async let broadETFs = dataSources.eastMoneyMarket ? fetchBroadETFs() : []
        async let usSectors = dataSources.eastMoneyMarket ? fetchUSSectors() : []
        async let news = dataSources.eastMoneyMarket ? fetchMarketNews() : []
        async let fundamentals = dataSources.eastMoneyMarket ? fetchFundamentals(stocks: stocks) : []
        async let stockDetails = dataSources.eastMoneyMarket ? fetchStockDetails(stocks: stocks) : []
        async let globalHistories = dataSources.historicalKLine ? fetchGlobalHistories() : []
        async let shortTermEmotion = dataSources.limitPool ? fetchShortTermEmotion() : nil
        async let globalMarkets = dataSources.eastMoneyMarket ? fetchGlobalMarkets() : []
        async let macroQuotes = dataSources.eastMoneyMarket ? fetchMacroMarketIndicators() : []
        let industrySectors: [SectorQuote] = await industries
        let conceptSectors: [SectorQuote] = await concepts
        let history: MarketVolumeHistory? = await volumeHistory
        let breadth: MarketBreadthSnapshot? = await breadthSnapshot
        let turnover: [TurnoverStock] = await turnoverTop
        let marketDistribution: MarketDistribution = await distribution
        let etfs: [ETFQuote] = await broadETFs
        let sectorsUS: [USSectorQuote] = await usSectors
        let marketNews: [ResearchItem] = await news
        let stockFundamentals: [StockFundamental] = await fundamentals
        let details: [StockDetailResearch] = await stockDetails
        let histories: [GlobalMarketHistory] = await globalHistories
        let emotion: ShortTermEmotion? = await shortTermEmotion
        let global: [GlobalMarketQuote] = await globalMarkets
        let macro: [MacroIndicator] = await macroQuotes
        let researchSummaries = buildResearchSummaries(stocks: stocks, fundamentals: stockFundamentals)
        let sectorDetails = await buildSectorDetails(
            industrySectors: industrySectors,
            conceptSectors: conceptSectors,
            distribution: marketDistribution,
            news: marketNews
        )
        let newsRadar = buildNewsRadar(news: marketNews, stockDetails: details, sectors: industrySectors + conceptSectors)
        let macroIndicators = macro + buildMacroIndicators(globalMarkets: global, histories: histories, indexes: indexes)
        let portfolioSnapshots = buildPortfolioSnapshots(positions: positions, details: details, fundamentals: stockFundamentals)
        let documents = scanLocalResearchDocuments(stocks: stocks)
        let notes = scanResearchNotes()
        let backtests = buildRuleBacktests()
        let statuses = buildSourceStatuses(
            industrySectors: industrySectors,
            conceptSectors: conceptSectors,
            volumeHistory: history,
            breadthSnapshot: breadth,
            turnoverTop: turnover,
            emotion: emotion,
            globalMarkets: global
        )

        let analysis = MarketAnalysis.build(
            indexes: indexes,
            industrySectors: industrySectors,
            conceptSectors: conceptSectors,
            volumeHistory: history,
            breadthSnapshot: breadth,
            turnoverTop: turnover,
            distribution: marketDistribution,
            broadETFs: etfs,
            usSectors: sectorsUS,
            news: marketNews,
            fundamentals: stockFundamentals,
            researchSummaries: researchSummaries,
            stockDetails: details,
            sectorDetails: sectorDetails,
            newsRadar: newsRadar,
            macroIndicators: macroIndicators,
            portfolioSnapshots: portfolioSnapshots,
            localResearchDocuments: documents,
            researchNotes: notes,
            ruleBacktests: backtests,
            globalHistories: histories,
            shortTermEmotion: emotion,
            globalMarkets: global,
            sourceStatuses: statuses
        )
        if analysis.breadth.total > 0 || !analysis.industrySectors.isEmpty || !analysis.turnoverTop.isEmpty || !analysis.shortTermEmotion.isEmpty {
            marketCache = (Date(), analysis)
        }
        return analysis
    }

    private func buildSourceStatuses(
        industrySectors: [SectorQuote],
        conceptSectors: [SectorQuote],
        volumeHistory: MarketVolumeHistory?,
        breadthSnapshot: MarketBreadthSnapshot?,
        turnoverTop: [TurnoverStock],
        emotion: ShortTermEmotion?,
        globalMarkets: [GlobalMarketQuote]
    ) -> [DataSourceStatus] {
        let now = Date()
        return [
            DataSourceStatus(
                id: "sector",
                name: "板块",
                state: industrySectors.isEmpty && conceptSectors.isEmpty ? .failed : (conceptSectors.isEmpty ? .partial : .ok),
                detail: industrySectors.isEmpty ? "板块榜为空" : "行业\(industrySectors.count) 概念\(conceptSectors.count)",
                updatedAt: now
            ),
            DataSourceStatus(
                id: "breadth",
                name: "涨跌家数",
                state: breadthSnapshot == nil ? .failed : .ok,
                detail: breadthSnapshot.map { "涨\($0.advancers) 跌\($0.decliners)" } ?? "腾讯指数扩展为空",
                updatedAt: now
            ),
            DataSourceStatus(
                id: "volume",
                name: "历史量能",
                state: volumeHistory == nil ? .failed : .ok,
                detail: volumeHistory?.volumeRatio5d.map { String(format: "5日量比 %.2fx", $0) } ?? "历史K线为空",
                updatedAt: now
            ),
            DataSourceStatus(
                id: "turnover",
                name: "成交额榜",
                state: turnoverTop.isEmpty ? .failed : .partial,
                detail: turnoverTop.isEmpty ? "东财榜单为空" : "东财延迟源 \(turnoverTop.count) 条",
                updatedAt: now
            ),
            DataSourceStatus(
                id: "emotion",
                name: "短线情绪",
                state: (emotion?.isEmpty ?? true) ? .failed : .ok,
                detail: emotion.map { "涨停\($0.limitUpCount) 炸板\($0.brokenLimitCount)" } ?? "涨停池为空",
                updatedAt: now
            ),
            DataSourceStatus(
                id: "global",
                name: "外围",
                state: globalMarkets.isEmpty ? .failed : .ok,
                detail: globalMarkets.isEmpty ? "外围指数为空" : "全球指数 \(globalMarkets.count) 个",
                updatedAt: now
            ),
        ]
    }

    private func fetchIndustrySectors(allowSinaFallback: Bool = true) async -> [SectorQuote] {
        let eastMoney = await fetchSectorRank(kind: .industry)
        if !eastMoney.isEmpty {
            return eastMoney
        }
        guard allowSinaFallback else { return [] }
        return await fetchSinaIndustrySectors()
    }

    /// Fetch quotes in batch from sqt.gtimg.cn, with trend data
    func fetchQuotesAndTrends(stocks: [StockConfig]) async -> [StockQuote] {
        let codes = stocks.map { $0.tencentCode }.joined(separator: ",")
        guard !codes.isEmpty else { return [] }

        do {
            var quotes = try await fetchBatchQuotes(codes: codes)
            // Try to fetch trend data (may fail due to WAF)
            for i in 0..<quotes.count {
                if let trend = try? await fetchTrend(code: stocks[i].tencentCode) {
                    quotes[i].trendPoints = trend
                }
            }
            return quotes
        } catch {
            return []
        }
    }

    func emptyMarketAnalysis(indexes: [IndexQuote], reason: String) -> MarketAnalysis {
        MarketAnalysis.build(
            indexes: indexes,
            industrySectors: [],
            conceptSectors: [],
            volumeHistory: nil,
            breadthSnapshot: nil,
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
            shortTermEmotion: nil,
            globalMarkets: [],
            sourceStatuses: [
                DataSourceStatus(
                    id: "disabled",
                    name: "大盘数据",
                    state: .waiting,
                    detail: reason,
                    updatedAt: Date()
                )
            ]
        )
    }

    private func fetchBatchQuotes(codes: String) async throws -> [StockQuote] {
        try await withRetry(maxRetries: maxRetries) {
            let urlStr = "\(self.quoteBase)\(codes)"
            guard let url = URL(string: urlStr) else { throw URLError(.badURL) }
            var req = URLRequest(url: url)
            req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
            let (data, _) = try await self.session.data(for: req)
            // Try GBK first, then UTF-8
            let text: String
            let gbkEnc = CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue))
            if let s = String(data: data, encoding: String.Encoding(rawValue: gbkEnc)) {
                text = s
            } else if let s = String(data: data, encoding: .utf8) {
                text = s
            } else {
                throw URLError(.cannotDecodeContentData)
            }
            return parseBatchQuotes(text)
        }
    }

    private func parseBatchQuotes(_ text: String) -> [StockQuote] {
        var quotes: [StockQuote] = []
        let lines = text.components(separatedBy: "\n")
        for line in lines {
            let trimmed = line.trimmingCharacters(in: CharacterSet.whitespaces)
            guard trimmed.hasPrefix("v_"),
                  let quoteStr = trimmed.components(separatedBy: "\"").dropFirst().first else { continue }
            let fields = quoteStr.components(separatedBy: "~")
            guard fields.count >= 50 else { continue }
            // sqt.gtimg.cn format:
            // [0]=market (1=sh, 51=sz), [1]=name, [2]=code, [3]=price, [4]=prevClose, [5]=open,
            // [6]=volume, [32]=changePct, [33]=high, [34]=low, [37]=amount
            let marketCode = fields[0]
            let market = marketCode == "1" ? "sh" : "sz"
            let rawCode = fields[2]
            let code = "\(market)\(rawCode)"
            let name = fields[1]
            let price = Double(fields[3]) ?? 0
            let prevClose = Double(fields[4]) ?? 0
            let open = Double(fields[5]) ?? 0
            let high = Double(fields[33]) ?? price
            let low = Double(fields[34]) ?? price
            let changePct = Double(fields[32]) ?? 0
            let changeAmt = price - prevClose
            let amplitude = prevClose > 0 ? (high - low) / prevClose * 100 : 0
            let volume = Int(fields[6]) ?? 0
            let amount = Double(fields[37]) ?? 0

            quotes.append(StockQuote(
                code: code,
                name: name,
                price: price,
                high: high,
                low: low,
                open: open,
                prevClose: prevClose,
                volume: volume,
                amount: amount,
                changePct: changePct,
                changeAmt: changeAmt,
                speed: changePct,
                amplitude: amplitude,
                volumeRatio: 0,
                trendPoints: []
            ))
        }
        return quotes
    }

    private func fetchTrend(code: String) async throws -> [TrendPoint] {
        try await withRetry(maxRetries: 1) {
            let ts = Int(Date().timeIntervalSince1970 * 1000)
            let urlStr = "\(self.trendBase)?code=\(code)&_=\(ts)"
            guard let url = URL(string: urlStr) else { throw URLError(.badURL) }
            var req = URLRequest(url: url)
            req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
            let (data, _) = try await self.session.data(for: req)
            let decoder = JSONDecoder()
            let resp = try decoder.decode(TencentMinuteResponse.self, from: data)
            return resp.toTrendPoints()
        }
    }

    /// Fetch indexes from sqt.gtimg.cn
    func fetchIndexes() async -> [IndexQuote] {
        let codes = ["s_sh000001", "s_sz399001", "s_sz399006", "s_sh000688"]
        let names = ["上证指数", "深证成指", "创业板指", "科创50"]
        let codeStr = codes.joined(separator: ",")

        do {
            let urlStr = "\(quoteBase)\(codeStr)"
            guard let url = URL(string: urlStr) else { return [] }
            var req = URLRequest(url: url)
            req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
            let (data, _) = try await self.session.data(for: req)
            let gbkEnc = CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue))
            let text: String
            if let s = String(data: data, encoding: String.Encoding(rawValue: gbkEnc)) {
                text = s
            } else if let s = String(data: data, encoding: .utf8) {
                text = s
            } else { return [] }
            return parseIndexQuotes(text, names: names)
        } catch {
            print("[SB] index error: \(error)")
            return []
        }
    }

    private func parseIndexQuotes(_ text: String, names: [String]) -> [IndexQuote] {
        var results: [IndexQuote] = []
        let lines = text.components(separatedBy: "\n")
        for line in lines {
            let trimmed = line.trimmingCharacters(in: CharacterSet.whitespaces)
            guard trimmed.hasPrefix("v_s_"),
                  let quoteStr = trimmed.components(separatedBy: "\"").dropFirst().first else { continue }
            let fields = quoteStr.components(separatedBy: "~")
            guard fields.count >= 9 else { continue }
            // Index format: market~name~code~price~changeAmt~changePct~volume~...~amount~ZS...
            let code = fields[2]
            let name: String
            if code == "000001" { name = "上证指数" }
            else if code == "399001" { name = "深证成指" }
            else if code == "399006" { name = "创业板指" }
            else if code == "000688" { name = "科创50" }
            else { name = fields[1] }
            let price = Double(fields[3]) ?? 0
            let changePct = Double(fields[5]) ?? 0
            let changeAmt = Double(fields[4]) ?? 0
            let amount = (Double(fields[7]) ?? 0) * 10_000

            results.append(IndexQuote(
                name: name, code: code,
                price: price, changePct: changePct, changeAmt: changeAmt, amount: amount
            ))
        }
        let nameOrder = Dictionary(uniqueKeysWithValues: names.enumerated().map { ($1, $0) })
        results.sort { (nameOrder[$0.name] ?? 99) < (nameOrder[$1.name] ?? 99) }
        return results
    }

    private func fetchSectorRank(kind: SectorKind) async -> [SectorQuote] {
        let fs = kind == .industry ? "m:90+t:2" : "m:90+t:3"
        let fields = "f12,f14,f3,f6,f62,f104,f105,f106,f128,f136,f109,f127,f164"
        let primary = await fetchSectorRank(kind: kind, baseURL: eastMoneyListBase, fs: fs, fields: fields)
        if !primary.isEmpty {
            return primary
        }
        return await fetchSectorRank(kind: kind, baseURL: eastMoneyDelayListBase, fs: fs, fields: fields)
    }

    private func fetchSectorRank(kind: SectorKind, baseURL: String, fs: String, fields: String) async -> [SectorQuote] {
        do {
            return try await withRetry(maxRetries: maxRetries) {
                var comps = URLComponents(string: baseURL)!
                comps.queryItems = [
                    URLQueryItem(name: "pn", value: "1"),
                    URLQueryItem(name: "pz", value: "60"),
                    URLQueryItem(name: "po", value: "1"),
                    URLQueryItem(name: "np", value: "1"),
                    URLQueryItem(name: "fltt", value: "2"),
                    URLQueryItem(name: "invt", value: "2"),
                    URLQueryItem(name: "fid", value: "f3"),
                    URLQueryItem(name: "fs", value: fs),
                    URLQueryItem(name: "fields", value: fields),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36", forHTTPHeaderField: "User-Agent")
                req.setValue("https://quote.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneySectorResponse.self, from: data)
                return resp.toSectorQuotes()
            }
        } catch {
            print("[SB] sector error: \(kind) \(baseURL) \(error)")
            return []
        }
    }

    private func fetchSinaIndustrySectors() async -> [SectorQuote] {
        do {
            return try await withRetry(maxRetries: maxRetries) {
                guard let url = URL(string: "https://vip.stock.finance.sina.com.cn/q/view/newSinaHy.php") else {
                    throw URLError(.badURL)
                }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://finance.sina.com.cn/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.session.data(for: req)
                let text: String
                let gbkEnc = CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue))
                if let decoded = String(data: data, encoding: String.Encoding(rawValue: gbkEnc)) {
                    text = decoded
                } else if let decoded = String(data: data, encoding: .utf8) {
                    text = decoded
                } else {
                    throw URLError(.cannotDecodeContentData)
                }
                return self.parseSinaIndustrySectors(text)
            }
        } catch {
            print("[SB] sina industry error: \(error)")
            return []
        }
    }

    private func parseSinaIndustrySectors(_ text: String) -> [SectorQuote] {
        var sectors: [SectorQuote] = []
        let pattern = #""([^"]+)":"([^"]+)""#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        for match in regex.matches(in: text, range: range) {
            guard match.numberOfRanges >= 3,
                  let valueRange = Range(match.range(at: 2), in: text) else { continue }
            let fields = String(text[valueRange]).components(separatedBy: ",")
            guard fields.count >= 14 else { continue }
            let code = fields[0]
            let name = fields[1]
            let changePct = Double(fields[5]) ?? 0
            let amount = Double(fields[7]) ?? 0
            let leaderName = fields[13]
            let leaderChangePct = Double(fields[9])
            let stockCount = Int(fields[2])

            sectors.append(SectorQuote(
                id: code,
                name: name,
                changePct: changePct,
                fiveDayChangePct: nil,
                tenDayChangePct: nil,
                amount: amount,
                mainNetInflow: nil,
                fiveDayMainNetInflow: nil,
                leadingStockName: leaderName,
                leadingStockChangePct: leaderChangePct,
                advancers: stockCount,
                decliners: nil,
                unchanged: nil
            ))
        }
        return sectors.sorted { $0.changePct > $1.changePct }
    }

    private func fetchMarketVolumeHistory() async -> MarketVolumeHistory? {
        async let shEMLines = fetchEastMoneyIndexDailyKLines(secid: "1.000001")
        async let szEMLines = fetchEastMoneyIndexDailyKLines(secid: "0.399001")
        async let shTencentLines = fetchIndexDailyKLines(code: "sh000001")
        async let szTencentLines = fetchIndexDailyKLines(code: "sz399001")
        let shEM = await shEMLines
        let szEM = await szEMLines
        if !shEM.isEmpty, !szEM.isEmpty {
            return buildVolumeHistory(sh: shEM, sz: szEM)
        }
        let sh = await shTencentLines
        let sz = await szTencentLines
        return buildVolumeHistory(sh: sh, sz: sz)
    }

    private func fetchMarketBreadthSnapshot() async -> MarketBreadthSnapshot? {
        if let eastMoneySnapshot = await fetchEastMoneyMarketBreadthSnapshot() {
            return eastMoneySnapshot
        }

        async let shSnapshot = fetchIndexBreadthSnapshot(code: "sh000001")
        async let szSnapshot = fetchIndexBreadthSnapshot(code: "sz399001")
        let sh = await shSnapshot
        let sz = await szSnapshot

        switch (sh, sz) {
        case let (.some(lhs), .some(rhs)):
            return MarketBreadthSnapshot(
                advancers: lhs.advancers + rhs.advancers,
                decliners: lhs.decliners + rhs.decliners,
                unchanged: lhs.unchanged + rhs.unchanged
            )
        case let (.some(snapshot), .none), let (.none, .some(snapshot)):
            return snapshot
        case (.none, .none):
            return nil
        }
    }

    private func fetchEastMoneyMarketBreadthSnapshot() async -> MarketBreadthSnapshot? {
        do {
            return try await withRetry(maxRetries: maxRetries) {
                var comps = URLComponents(string: "https://push2delay.eastmoney.com/api/qt/ulist.np/get")!
                comps.queryItems = [
                    URLQueryItem(name: "fltt", value: "2"),
                    URLQueryItem(name: "fields", value: "f104,f105,f106"),
                    URLQueryItem(name: "secids", value: "1.000001,0.399001"),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://quote.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneyBreadthResponse.self, from: data)
                return resp.toSnapshot()
            }
        } catch {
            print("[SB] eastmoney breadth error: \(error)")
            return nil
        }
    }

    private func fetchIndexBreadthSnapshot(code: String) async -> MarketBreadthSnapshot? {
        do {
            return try await withRetry(maxRetries: maxRetries) {
                let urlStr = "https://web.ifzq.gtimg.cn/appstock/app/fqkline/get?param=\(code),day,,,1,qfq"
                guard let url = URL(string: urlStr) else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://gu.qq.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.session.data(for: req)
                let resp = try JSONDecoder().decode(TencentDailyKLineResponse.self, from: data)
                return resp.breadthSnapshot(for: code)
            }
        } catch {
            print("[SB] breadth error: \(code) \(error)")
            return nil
        }
    }

    private func fetchIndexDailyKLines(code: String) async -> [IndexDailyKLine] {
        do {
            return try await withRetry(maxRetries: maxRetries) {
                let urlStr = "https://web.ifzq.gtimg.cn/appstock/app/fqkline/get?param=\(code),day,,,24,qfq"
                guard let url = URL(string: urlStr) else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://gu.qq.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.session.data(for: req)
                let resp = try JSONDecoder().decode(TencentDailyKLineResponse.self, from: data)
                return resp.lines(for: code)
            }
        } catch {
            print("[SB] index daily k error: \(code) \(error)")
            return []
        }
    }

    private func fetchEastMoneyIndexDailyKLines(secid: String) async -> [IndexDailyKLine] {
        do {
            return try await withRetry(maxRetries: maxRetries) {
                var comps = URLComponents(string: "https://push2his.eastmoney.com/api/qt/stock/kline/get")!
                comps.queryItems = [
                    URLQueryItem(name: "secid", value: secid),
                    URLQueryItem(name: "fields1", value: "f1,f2,f3,f4,f5,f6"),
                    URLQueryItem(name: "fields2", value: "f51,f52,f53,f54,f55,f56,f57,f58,f59,f60,f61"),
                    URLQueryItem(name: "klt", value: "101"),
                    URLQueryItem(name: "fqt", value: "1"),
                    URLQueryItem(name: "beg", value: "20250101"),
                    URLQueryItem(name: "end", value: "20500101"),
                    URLQueryItem(name: "lmt", value: "30"),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://quote.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneyKLineResponse.self, from: data)
                return resp.toLines()
            }
        } catch {
            print("[SB] eastmoney kline error: \(secid) \(error)")
            return []
        }
    }

    private func fetchTurnoverTop(limit: Int = 20) async -> [TurnoverStock] {
        do {
            return try await withRetry(maxRetries: maxRetries) {
                var comps = URLComponents(string: self.eastMoneyDelayListBase)!
                comps.queryItems = [
                    URLQueryItem(name: "pn", value: "1"),
                    URLQueryItem(name: "pz", value: "\(limit)"),
                    URLQueryItem(name: "po", value: "1"),
                    URLQueryItem(name: "np", value: "1"),
                    URLQueryItem(name: "fltt", value: "2"),
                    URLQueryItem(name: "invt", value: "2"),
                    URLQueryItem(name: "fid", value: "f6"),
                    URLQueryItem(name: "fs", value: "m:0 t:6,m:0 t:80,m:1 t:2,m:1 t:23"),
                    URLQueryItem(name: "fields", value: "f12,f14,f2,f3,f6,f20,f21,f100"),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://quote.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneyTurnoverResponse.self, from: data)
                return resp.toStocks()
            }
        } catch {
            print("[SB] turnover top error: \(error)")
            return []
        }
    }

    private func fetchMarketDistribution() async -> MarketDistribution {
        var allStocks: [TurnoverStock] = []
        var seen: Set<String> = []
        for page in 1...60 {
            let stocks = await fetchMarketDistributionPage(page: page, pageSize: 100)
            if stocks.isEmpty { break }
            for stock in stocks where !seen.contains(stock.code) {
                seen.insert(stock.code)
                allStocks.append(stock)
            }
            if stocks.count < 100 { break }
        }
        guard !allStocks.isEmpty else { return .empty }
        return MarketDistribution(
            sampleCount: allStocks.count,
            upFivePctCount: allStocks.filter { $0.changePct >= 5 }.count,
            downFivePctCount: allStocks.filter { $0.changePct <= -5 }.count,
            upTwoPctCount: allStocks.filter { $0.changePct >= 2 }.count,
            downTwoPctCount: allStocks.filter { $0.changePct <= -2 }.count,
            medianChangePct: median(allStocks.map(\.changePct)),
            strongStocks: Array(allStocks.sorted { $0.changePct > $1.changePct }.prefix(12)),
            weakStocks: Array(allStocks.sorted { $0.changePct < $1.changePct }.prefix(12)),
            activeStocks: Array(allStocks.sorted { $0.amount > $1.amount }.prefix(12))
        )
    }

    private func fetchMarketDistributionPage(page: Int, pageSize: Int) async -> [TurnoverStock] {
        do {
            return try await withRetry(maxRetries: 1) {
                var comps = URLComponents(string: self.eastMoneyDelayListBase)!
                comps.queryItems = [
                    URLQueryItem(name: "pn", value: "\(page)"),
                    URLQueryItem(name: "pz", value: "\(pageSize)"),
                    URLQueryItem(name: "po", value: "1"),
                    URLQueryItem(name: "np", value: "1"),
                    URLQueryItem(name: "fltt", value: "2"),
                    URLQueryItem(name: "invt", value: "2"),
                    URLQueryItem(name: "fid", value: "f3"),
                    URLQueryItem(name: "fs", value: "m:0 t:6,m:0 t:80,m:1 t:2,m:1 t:23"),
                    URLQueryItem(name: "fields", value: "f12,f14,f2,f3,f6,f20,f21,f100"),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://quote.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneyTurnoverResponse.self, from: data)
                return resp.toStocks()
            }
        } catch {
            print("[SB] market distribution page error: \(page) \(error)")
            return []
        }
    }

    private func fetchBroadETFs() async -> [ETFQuote] {
        let secids = [
            "1.510300", // 沪深300ETF
            "1.510500", // 中证500ETF
            "1.588000", // 科创50ETF
            "0.159915", // 创业板ETF
            "0.159919", // 沪深300ETF
            "0.159949", // 创业板50ETF
        ]
        var quotes: [ETFQuote] = []
        for secid in secids {
            if let quote = await fetchETFQuote(secid: secid) {
                quotes.append(quote)
            }
        }
        return quotes
    }

    private func fetchUSSectors() async -> [USSectorQuote] {
        let sectors: [(String, String, String, [String])] = [
            ("technology", "科技 XLK", "XLK", ["106.XLK", "105.XLK"]),
            ("finance", "金融 XLF", "XLF", ["106.XLF", "105.XLF"]),
            ("healthcare", "医疗 XLV", "XLV", ["106.XLV", "105.XLV"]),
            ("energy", "能源 XLE", "XLE", ["106.XLE", "105.XLE"]),
            ("consumer", "可选消费 XLY", "XLY", ["106.XLY", "105.XLY"]),
            ("staples", "必需消费 XLP", "XLP", ["106.XLP", "105.XLP"]),
            ("industrial", "工业 XLI", "XLI", ["106.XLI", "105.XLI"]),
            ("utilities", "公用事业 XLU", "XLU", ["106.XLU", "105.XLU"]),
            ("materials", "材料 XLB", "XLB", ["106.XLB", "105.XLB"]),
            ("realestate", "地产 XLRE", "XLRE", ["106.XLRE", "105.XLRE"]),
        ]
        var result: [USSectorQuote] = []
        for sector in sectors {
            if let quote = await fetchNasdaqSector(symbol: sector.2, id: sector.0, name: sector.1) {
                result.append(quote)
                continue
            }
            var resolved: ETFQuote?
            for secid in sector.3 {
                if let quote = await fetchETFQuote(secid: secid) {
                    resolved = quote
                    break
                }
            }
            if resolved == nil {
                resolved = await fetchYahooETFQuote(symbol: sector.2, fallbackName: sector.1)
            }
            if let quote = resolved {
                result.append(USSectorQuote(
                    id: sector.0,
                    name: sector.1,
                    etfCode: quote.code,
                    price: quote.price,
                    changePct: quote.changePct,
                    amount: quote.amount,
                    history: [],
                    changePct30d: nil,
                    volatility: nil
                ))
            }
        }
        return result
    }

    private func fetchNasdaqSector(symbol: String, id: String, name: String) async -> USSectorQuote? {
        async let quoteTask = fetchNasdaqETFInfo(symbol: symbol, fallbackName: name)
        async let historyTask = fetchNasdaqETFHistory(symbol: symbol)
        guard let quote = await quoteTask else { return nil }
        let history = await historyTask
        let closes = history.map(\.amount)
        let change: Double?
        if let first = closes.first, let last = closes.last, first > 0 {
            change = (last - first) / first * 100
        } else {
            change = nil
        }
        return USSectorQuote(
            id: id,
            name: name,
            etfCode: quote.code,
            price: quote.price,
            changePct: quote.changePct,
            amount: quote.amount,
            history: history,
            changePct30d: change,
            volatility: dailyVolatility(closes)
        )
    }

    private func fetchNasdaqETFInfo(symbol: String, fallbackName: String) async -> ETFQuote? {
        do {
            return try await withRetry(maxRetries: 1) {
                guard let url = URL(string: "https://api.nasdaq.com/api/quote/\(symbol)/info?assetclass=etf") else {
                    throw URLError(.badURL)
                }
                var req = URLRequest(url: url)
                applyNasdaqHeaders(&req)
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(NasdaqQuoteInfoResponse.self, from: data)
                return resp.toETFQuote(symbol: symbol, fallbackName: fallbackName)
            }
        } catch {
            print("[SB] nasdaq etf info error: \(symbol) \(error)")
            return nil
        }
    }

    private func fetchNasdaqETFHistory(symbol: String) async -> [MarketTurnoverPoint] {
        do {
            return try await withRetry(maxRetries: 1) {
                let formatter = DateFormatter()
                formatter.calendar = Calendar(identifier: .gregorian)
                formatter.locale = Locale(identifier: "en_US_POSIX")
                formatter.timeZone = TimeZone(identifier: "America/New_York")
                formatter.dateFormat = "yyyy-MM-dd"
                let to = formatter.string(from: Date())
                let from = formatter.string(from: Calendar(identifier: .gregorian).date(byAdding: .day, value: -45, to: Date()) ?? Date())
                guard let url = URL(string: "https://api.nasdaq.com/api/quote/\(symbol)/historical?assetclass=etf&fromdate=\(from)&todate=\(to)&limit=9999") else {
                    throw URLError(.badURL)
                }
                var req = URLRequest(url: url)
                applyNasdaqHeaders(&req)
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(NasdaqHistoricalResponse.self, from: data)
                return resp.toPoints()
            }
        } catch {
            print("[SB] nasdaq etf history error: \(symbol) \(error)")
            return []
        }
    }

    private func applyNasdaqHeaders(_ req: inout URLRequest) {
        req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36", forHTTPHeaderField: "User-Agent")
        req.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        req.setValue("https://www.nasdaq.com/", forHTTPHeaderField: "Referer")
        req.setValue("https://www.nasdaq.com", forHTTPHeaderField: "Origin")
    }

    private func fetchYahooETFQuote(symbol: String, fallbackName: String) async -> ETFQuote? {
        do {
            return try await withRetry(maxRetries: 1) {
                var comps = URLComponents(string: "https://query1.finance.yahoo.com/v7/finance/quote")!
                comps.queryItems = [
                    URLQueryItem(name: "symbols", value: symbol),
                    URLQueryItem(name: "fields", value: "regularMarketPrice,regularMarketChangePercent,regularMarketVolume,shortName"),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(YahooQuoteResponse.self, from: data)
                return resp.toETFQuote(symbol: symbol, fallbackName: fallbackName)
            }
        } catch {
            print("[SB] yahoo etf quote error: \(symbol) \(error)")
            return nil
        }
    }

    private func fetchETFQuote(secid: String) async -> ETFQuote? {
        do {
            return try await withRetry(maxRetries: 1) {
                var comps = URLComponents(string: "https://push2delay.eastmoney.com/api/qt/stock/get")!
                comps.queryItems = [
                    URLQueryItem(name: "secid", value: secid),
                    URLQueryItem(name: "fields", value: "f43,f57,f58,f59,f170,f6"),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://quote.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneyETFQuoteResponse.self, from: data)
                return resp.toQuote(secid: secid)
            }
        } catch {
            print("[SB] etf quote error: \(secid) \(error)")
            return nil
        }
    }

    private func fetchMarketNews() async -> [ResearchItem] {
        do {
            return try await withRetry(maxRetries: 1) {
                var comps = URLComponents(string: "https://np-listapi.eastmoney.com/comm/web/getFastNewsList")!
                comps.queryItems = [
                    URLQueryItem(name: "client", value: "web"),
                    URLQueryItem(name: "biz", value: "web_724"),
                    URLQueryItem(name: "fastColumn", value: "102"),
                    URLQueryItem(name: "sortEnd", value: ""),
                    URLQueryItem(name: "pageSize", value: "12"),
                    URLQueryItem(name: "req_trace", value: UUID().uuidString),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://finance.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneyFastNewsResponse.self, from: data)
                return resp.toItems()
            }
        } catch {
            print("[SB] market news error: \(error)")
            return []
        }
    }

    private func fetchFundamentals(stocks: [StockConfig]) async -> [StockFundamental] {
        var result: [StockFundamental] = []
        for stock in stocks.prefix(12) {
            if let item = await fetchFundamental(stock: stock) {
                result.append(item)
            }
        }
        return result
    }

    private func fetchFundamental(stock: StockConfig) async -> StockFundamental? {
        do {
            return try await withRetry(maxRetries: 1) {
                var comps = URLComponents(string: "https://push2delay.eastmoney.com/api/qt/stock/get")!
                comps.queryItems = [
                    URLQueryItem(name: "secid", value: stock.secid),
                    URLQueryItem(name: "fields", value: "f57,f58,f162,f167,f168,f100,f113,f114"),
                    URLQueryItem(name: "fltt", value: "2"),
                    URLQueryItem(name: "invt", value: "2"),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://quote.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneyFundamentalResponse.self, from: data)
                return resp.toFundamental(fallback: stock)
            }
        } catch {
            print("[SB] fundamental error: \(stock.code) \(error)")
            return nil
        }
    }

    private func buildResearchSummaries(
        stocks: [StockConfig],
        fundamentals: [StockFundamental]
    ) -> [StockResearchSummary] {
        let map = Dictionary(uniqueKeysWithValues: fundamentals.map { ($0.code, $0) })
        return stocks.prefix(12).map { stock in
            let fundamental = map[stock.code]
            var positives: [String] = []
            var risks: [String] = []
            if let pe = fundamental?.pe {
                if pe > 0 && pe < 20 { positives.append("PE 较低") }
                if pe > 80 { risks.append("PE 偏高") }
            }
            if let pb = fundamental?.pb {
                if pb > 0 && pb < 2 { positives.append("PB 较低") }
                if pb > 8 { risks.append("PB 偏高") }
            }
            if positives.isEmpty { positives.append("等待更多财务数据") }
            if risks.isEmpty { risks.append("未触发估值风险阈值") }
            let industry = fundamental?.industry ?? "行业待确认"
            let summary = "\(stock.name)：所属 \(industry)，估值数据\(fundamental == nil ? "暂不可用" : "已加载")。"
            return StockResearchSummary(
                id: stock.code,
                code: stock.code,
                name: stock.name,
                summary: summary,
                positives: positives,
                risks: risks
            )
        }
    }

    private func fetchStockDetails(stocks: [StockConfig]) async -> [StockDetailResearch] {
        var result: [StockDetailResearch] = []
        for stock in stocks.prefix(10) {
            async let quoteTask = fetchStockQuoteSnapshot(stock: stock)
            async let historyTask = fetchStockDailyHistory(stock: stock)
            async let newsTask = fetchStockNews(stock: stock)
            async let announcementsTask = fetchStockAnnouncements(stock: stock)
            async let reportsTask = fetchStockReports(stock: stock)
            async let fundTask = fetchStockFundFlow(stock: stock)
            async let dragonTigerTask = fetchStockDragonTiger(stock: stock)
            async let lockupTask = fetchStockLockup(stock: stock)
            async let qaTask = fetchStockInvestorQA(stock: stock)
            let quote = await quoteTask
            let history = await historyTask
            let news = await newsTask
            let announcements = await announcementsTask
            let reports = await reportsTask
            let fund = await fundTask
            let dragonTiger = await dragonTigerTask
            let lockup = await lockupTask
            let qa = await qaTask
            result.append(StockDetailResearch(
                id: stock.code,
                code: stock.code,
                name: quote?.name ?? stock.name,
                market: stock.market,
                latestPrice: quote?.price,
                changePct: quote?.changePct,
                volumeRatio: quote?.volumeRatio,
                amount: quote?.amount,
                industry: quote?.industry ?? "",
                concepts: quote?.concepts ?? [],
                history: history,
                news: news,
                announcements: announcements,
                reports: reports,
                marginBalance: nil,
                marginChangePct: nil,
                mainNetInflow: fund,
                holderCount: nil,
                dividendYield: nil,
                dragonTigerReason: dragonTiger.first?.title,
                lockupDate: lockup.first?.date,
                investorQuestions: qa
            ))
        }
        return result
    }

    private func fetchStockQuoteSnapshot(stock: StockConfig) async -> StockDetailQuoteSnapshot? {
        do {
            return try await withRetry(maxRetries: 1) {
                var comps = URLComponents(string: "https://push2delay.eastmoney.com/api/qt/stock/get")!
                comps.queryItems = [
                    URLQueryItem(name: "secid", value: stock.secid),
                    URLQueryItem(name: "fields", value: "f43,f57,f58,f59,f60,f170,f47,f48,f50,f62,f100,f116,f117"),
                    URLQueryItem(name: "fltt", value: "2"),
                    URLQueryItem(name: "invt", value: "2"),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://quote.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneyStockSnapshotResponse.self, from: data)
                return resp.toSnapshot(fallback: stock)
            }
        } catch {
            print("[SB] stock snapshot error: \(stock.code) \(error)")
            return nil
        }
    }

    private func fetchStockDailyHistory(stock: StockConfig) async -> [StockHistoryPoint] {
        do {
            return try await withRetry(maxRetries: 1) {
                var comps = URLComponents(string: "https://push2his.eastmoney.com/api/qt/stock/kline/get")!
                comps.queryItems = [
                    URLQueryItem(name: "secid", value: stock.secid),
                    URLQueryItem(name: "fields1", value: "f1,f2,f3,f4,f5,f6"),
                    URLQueryItem(name: "fields2", value: "f51,f52,f53,f54,f55,f56,f57,f58,f59,f60,f61"),
                    URLQueryItem(name: "klt", value: "101"),
                    URLQueryItem(name: "fqt", value: "1"),
                    URLQueryItem(name: "beg", value: "20250101"),
                    URLQueryItem(name: "end", value: "20500101"),
                    URLQueryItem(name: "lmt", value: "60"),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://quote.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneyStockKLineResponse.self, from: data)
                return resp.toStockPoints()
            }
        } catch {
            print("[SB] stock history error: \(stock.code) \(error)")
            return []
        }
    }

    private func fetchStockNews(stock: StockConfig) async -> [ResearchItem] {
        await fetchStockInfoItems(stock: stock, reportName: "RPT_STOCK_NEWS", source: "东财新闻", limit: 6)
    }

    private func fetchStockAnnouncements(stock: StockConfig) async -> [ResearchItem] {
        await fetchStockInfoItems(stock: stock, reportName: "RPT_LA_CNINFO_SEARCH", source: "公告", limit: 6)
    }

    private func fetchStockReports(stock: StockConfig) async -> [ResearchItem] {
        await fetchStockInfoItems(stock: stock, reportName: "RPT_RESEARCHREPORT_LIST", source: "研报", limit: 6)
    }

    private func fetchStockDragonTiger(stock: StockConfig) async -> [ResearchItem] {
        await fetchStockInfoItems(stock: stock, reportName: "RPT_DAILYBILLBOARD_DETAILS", source: "龙虎榜", limit: 3)
    }

    private func fetchStockLockup(stock: StockConfig) async -> [ResearchItem] {
        await fetchStockInfoItems(stock: stock, reportName: "RPT_LIFT_STAGE", source: "限售解禁", limit: 3)
    }

    private func fetchStockInvestorQA(stock: StockConfig) async -> [ResearchItem] {
        await fetchStockInfoItems(stock: stock, reportName: "RPT_IR_INTERACTIVE", source: "互动问答", limit: 5)
    }

    private func fetchStockInfoItems(stock: StockConfig, reportName: String, source: String, limit: Int) async -> [ResearchItem] {
        do {
            return try await withRetry(maxRetries: 1) {
                var comps = URLComponents(string: "https://datacenter-web.eastmoney.com/api/data/v1/get")!
                comps.queryItems = [
                    URLQueryItem(name: "sortColumns", value: "NOTICE_DATE"),
                    URLQueryItem(name: "sortTypes", value: "-1"),
                    URLQueryItem(name: "pageSize", value: "\(limit)"),
                    URLQueryItem(name: "pageNumber", value: "1"),
                    URLQueryItem(name: "reportName", value: reportName),
                    URLQueryItem(name: "columns", value: "ALL"),
                    URLQueryItem(name: "filter", value: "(SECURITY_CODE=\"\(stock.code)\")"),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://data.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneyGenericInfoResponse.self, from: data)
                return resp.toItems(fallbackSource: source)
            }
        } catch {
            print("[SB] stock info error: \(stock.code) \(reportName) \(error)")
            return []
        }
    }

    private func fetchStockFundFlow(stock: StockConfig) async -> Double? {
        do {
            return try await withRetry(maxRetries: 1) {
                var comps = URLComponents(string: "https://push2delay.eastmoney.com/api/qt/stock/get")!
                comps.queryItems = [
                    URLQueryItem(name: "secid", value: stock.secid),
                    URLQueryItem(name: "fields", value: "f62"),
                    URLQueryItem(name: "fltt", value: "2"),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://quote.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneyStockSnapshotResponse.self, from: data)
                return resp.data?.f62?.value
            }
        } catch {
            return nil
        }
    }

    private func buildSectorDetails(
        industrySectors: [SectorQuote],
        conceptSectors: [SectorQuote],
        distribution: MarketDistribution,
        news: [ResearchItem]
    ) async -> [SectorDetailResearch] {
        let allStocks = distribution.strongStocks + distribution.weakStocks + distribution.activeStocks
        var details: [SectorDetailResearch] = []
        for sector in industrySectors.prefix(8) {
            let constituents = await fetchSectorConstituents(sector: sector)
            details.append(sectorDetail(
                from: sector,
                kind: "行业",
                stocks: constituents.isEmpty ? allStocks : constituents,
                news: news
            ))
        }
        for sector in conceptSectors.prefix(8) {
            let constituents = await fetchSectorConstituents(sector: sector)
            details.append(sectorDetail(
                from: sector,
                kind: "概念",
                stocks: constituents.isEmpty ? allStocks : constituents,
                news: news
            ))
        }
        return Array(details.prefix(18))
    }

    private func fetchSectorConstituents(sector: SectorQuote) async -> [TurnoverStock] {
        do {
            return try await withRetry(maxRetries: 1) {
                var comps = URLComponents(string: self.eastMoneyDelayListBase)!
                comps.queryItems = [
                    URLQueryItem(name: "pn", value: "1"),
                    URLQueryItem(name: "pz", value: "30"),
                    URLQueryItem(name: "po", value: "1"),
                    URLQueryItem(name: "np", value: "1"),
                    URLQueryItem(name: "fltt", value: "2"),
                    URLQueryItem(name: "invt", value: "2"),
                    URLQueryItem(name: "fid", value: "f6"),
                    URLQueryItem(name: "fs", value: "b:\(sector.id)"),
                    URLQueryItem(name: "fields", value: "f12,f14,f2,f3,f6,f20,f21,f100"),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://quote.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneyTurnoverResponse.self, from: data)
                return resp.toStocks()
            }
        } catch {
            print("[SB] sector constituents error: \(sector.id) \(error)")
            return []
        }
    }

    private func sectorDetail(from sector: SectorQuote, kind: String, stocks: [TurnoverStock], news: [ResearchItem]) -> SectorDetailResearch {
        let matchedStocks = stocks
            .filter { stock in
                stock.industry == sector.name || stock.industry.contains(sector.name) || sector.name.contains(stock.industry)
            }
            .sorted { $0.amount > $1.amount }
        let matchedNews = news.filter { item in
            item.title.contains(sector.name) || (sector.leadingStockName.map { item.title.contains($0) } ?? false)
        }
        return SectorDetailResearch(
            id: "\(kind)-\(sector.id)",
            name: sector.name,
            kind: kind,
            changePct: sector.changePct,
            fiveDayChangePct: sector.fiveDayChangePct,
            tenDayChangePct: sector.tenDayChangePct,
            amount: sector.amount,
            mainNetInflow: sector.mainNetInflow,
            fiveDayMainNetInflow: sector.fiveDayMainNetInflow,
            advancers: sector.advancers,
            decliners: sector.decliners,
            leadingStockName: sector.leadingStockName,
            leadingStockChangePct: sector.leadingStockChangePct,
            constituents: Array(matchedStocks.prefix(8)),
            news: Array(matchedNews.prefix(5))
        )
    }

    private func buildNewsRadar(news: [ResearchItem], stockDetails: [StockDetailResearch], sectors: [SectorQuote]) -> [NewsRadarGroup] {
        var groups: [NewsRadarGroup] = []
        let sectorNames = sectors.prefix(20).map(\.name)
        for name in sectorNames {
            let items = news.filter { $0.title.contains(name) }
            if !items.isEmpty {
                groups.append(NewsRadarGroup(id: "sector-\(name)", name: name, items: Array(items.prefix(6))))
            }
        }
        let stockItems = stockDetails.flatMap { detail in
            (detail.news + detail.announcements + detail.reports).map { (detail.name, $0) }
        }
        let grouped = Dictionary(grouping: stockItems, by: { $0.0 })
        for key in grouped.keys.sorted() {
            let items = grouped[key]?.map(\.1) ?? []
            if !items.isEmpty {
                groups.append(NewsRadarGroup(id: "stock-\(key)", name: key, items: Array(items.prefix(8))))
            }
        }
        if !news.isEmpty {
            groups.insert(NewsRadarGroup(id: "market", name: "市场快讯", items: Array(news.prefix(10))), at: 0)
        }
        return Array(groups.prefix(12))
    }

    private func buildMacroIndicators(
        globalMarkets: [GlobalMarketQuote],
        histories: [GlobalMarketHistory],
        indexes: [IndexQuote]
    ) -> [MacroIndicator] {
        var items: [MacroIndicator] = []
        let now = formatTradeDateForDisplay(Date())
        for quote in globalMarkets {
            items.append(MacroIndicator(
                id: "global-\(quote.id)",
                name: quote.name,
                value: quote.price.map { String(format: "%.2f", $0) } ?? "--",
                changePct: quote.changePct,
                source: "东方财富全球指数",
                updatedAt: now
            ))
        }
        for history in histories {
            items.append(MacroIndicator(
                id: "hist-\(history.id)",
                name: "\(history.name) 30日",
                value: optionalPctText(history.changePct30d),
                changePct: history.changePct30d,
                source: "历史K线",
                updatedAt: now
            ))
        }
        for index in indexes.prefix(4) {
            items.append(MacroIndicator(
                id: "cn-\(index.code)",
                name: index.name,
                value: String(format: "%.2f", index.price),
                changePct: index.changePct,
                source: "腾讯指数",
                updatedAt: now
            ))
        }
        return items
    }

    private func fetchMacroMarketIndicators() async -> [MacroIndicator] {
        let items: [(String, String, String, String)] = [
            ("usdindex", "美元指数", "外汇/宏观", "100.UDI"),
            ("usdcnh", "离岸人民币", "外汇/宏观", "133.USDCNH"),
            ("gold", "COMEX黄金", "贵金属", "101.GC00Y"),
            ("silver", "COMEX白银", "贵金属", "101.SI00Y"),
            ("goldspot", "伦敦金现", "贵金属", "119.XAUUSD"),
            ("silverspot", "伦敦银现", "贵金属", "119.XAGUSD"),
            ("oil", "WTI原油", "能源", "102.CL00Y"),
            ("brent", "布伦特原油", "能源", "102.B00Y"),
            ("copper", "LME铜", "小金属/工业金属", "113.CAD"),
            ("aluminum", "LME铝", "小金属/工业金属", "113.AHD"),
            ("zinc", "LME锌", "小金属/工业金属", "113.ZSD"),
            ("nickel", "LME镍", "小金属/工业金属", "113.NID"),
            ("tin", "LME锡", "小金属/工业金属", "113.SND"),
            ("lead", "LME铅", "小金属/工业金属", "113.PBD"),
            ("tungsten", "钨铁现货", "小金属/钨", "142.WFER"),
            ("tungstenAPT", "APT钨", "小金属/钨", "142.APT"),
            ("molybdenum", "钼铁", "小金属/钼", "142.MOFER"),
            ("vanadium", "钒铁", "小金属/钒", "142.VFER"),
            ("titanium", "海绵钛", "小金属/钛", "142.TISP"),
            ("magnesium", "镁锭", "小金属/镁", "142.MGIN"),
            ("cobalt", "电解钴", "小金属/钴", "142.COEL"),
            ("lithiumcarb", "电池级碳酸锂", "小金属/锂", "142.LICC995"),
            ("lithiumhyd", "氢氧化锂", "小金属/锂", "142.LIHY565"),
            ("rareearth", "稀土镨钕氧化物", "小金属/稀土", "142.PRND"),
            ("si-metal", "工业硅", "小金属/硅", "142.SIMT441"),
            ("a50", "富时A50", "股指期货", "100.CN00Y"),
        ]
        var result: [MacroIndicator] = []
        for item in items {
            if let quote = await fetchGlobalMarketQuote(id: item.0, fallbackName: item.1, region: item.2, secid: item.3) {
                result.append(MacroIndicator(
                    id: "macro-\(item.0)",
                    name: quote.name,
                    value: quote.price.map { String(format: "%.2f", $0) } ?? "--",
                    changePct: quote.changePct,
                    source: item.2,
                    updatedAt: formatTradeDateForDisplay(Date())
                ))
            }
        }
        return result
    }

    private func buildPortfolioSnapshots(
        positions: [PortfolioPosition],
        details: [StockDetailResearch],
        fundamentals: [StockFundamental]
    ) -> [PortfolioSnapshot] {
        guard !positions.isEmpty else { return [] }
        let detailMap = Dictionary(uniqueKeysWithValues: details.map { ($0.code, $0) })
        let fundamentalMap = Dictionary(uniqueKeysWithValues: fundamentals.map { ($0.code, $0) })
        let raw = positions.map { position -> (PortfolioPosition, Double, Double, String) in
            let price = detailMap[position.code]?.latestPrice ?? position.costPrice
            let marketValue = position.shares * price
            let costValue = position.shares * position.costPrice
            let industry = detailMap[position.code]?.industry.isEmpty == false ? detailMap[position.code]?.industry ?? "" : (fundamentalMap[position.code]?.industry ?? "")
            return (position, marketValue, costValue, industry)
        }
        let total = raw.map(\.1).reduce(0, +)
        return raw.map { item in
            let profit = item.1 - item.2
            return PortfolioSnapshot(
                id: item.0.code,
                code: item.0.code,
                name: item.0.name,
                marketValue: item.1,
                costValue: item.2,
                profit: profit,
                profitPct: item.2 > 0 ? profit / item.2 * 100 : nil,
                weightPct: total > 0 ? item.1 / total * 100 : 0,
                industry: item.3
            )
        }
        .sorted { $0.marketValue > $1.marketValue }
    }

    private func scanLocalResearchDocuments(stocks: [StockConfig]) -> [LocalResearchDocument] {
        let roots = [
            AppStoragePaths.researchDirectory,
            AppStoragePaths.reportsDirectory,
        ]
        let names = stocks.map(\.name)
        let allowed = Set(["pdf", "doc", "docx", "txt", "md", "csv", "xlsx", "xls"])
        var docs: [LocalResearchDocument] = []
        for root in roots {
            guard let enumerator = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey]) else { continue }
            for case let url as URL in enumerator {
                guard allowed.contains(url.pathExtension.lowercased()) else { continue }
                let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
                let linked = names.first { url.lastPathComponent.contains($0) }
                docs.append(LocalResearchDocument(
                    id: url.path,
                    title: url.deletingPathExtension().lastPathComponent,
                    path: url.path,
                    category: root.lastPathComponent,
                    modifiedAt: values?.contentModificationDate ?? .distantPast,
                    size: values?.fileSize ?? 0,
                    linkedName: linked
                ))
            }
        }
        return Array(docs.sorted { $0.modifiedAt > $1.modifiedAt }.prefix(30))
    }

    private func scanResearchNotes() -> [ResearchNoteRecord] {
        let dir = AppStoragePaths.reportsDirectory
        let files = ((try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.contentModificationDateKey])) ?? [])
            .filter { $0.pathExtension.lowercased() == "md" }
        return files.sorted {
            let l = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            let r = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            return l > r
        }
        .prefix(20)
        .map { url in
            let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            let preview = text.components(separatedBy: .newlines).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.dropFirst().prefix(2).joined(separator: " ")
            let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
            return ResearchNoteRecord(id: url.path, title: url.lastPathComponent, path: url.path, modifiedAt: modified, preview: preview)
        }
    }

    private func buildRuleBacktests() -> [RuleBacktestResult] {
        let history = MarketHistoryStore.shared.load().daily
        guard history.count >= 2 else {
            return [RuleBacktestResult(
                id: "history-waiting",
                name: "样本积累中",
                sampleCount: history.count,
                hitCount: 0,
                nextSampleCount: 0,
                averageNextTemperatureChange: nil,
                averageNextBreadthChange: nil,
                description: "需要至少 2 条每日记录后才能做事实型信号验证。"
            )]
        }

        func result(id: String, name: String, predicate: (DailyMarketRecord) -> Bool, description: String) -> RuleBacktestResult {
            var tempChanges: [Double] = []
            var breadthChanges: [Double] = []
            var hits = 0
            for idx in history.indices.dropLast() {
                let record = history[idx]
                guard predicate(record) else { continue }
                hits += 1
                let next = history[history.index(after: idx)]
                tempChanges.append(Double(next.temperature - record.temperature))
                breadthChanges.append(Double(next.advancers - record.advancers))
            }
            return RuleBacktestResult(
                id: id,
                name: name,
                sampleCount: history.count,
                hitCount: hits,
                nextSampleCount: tempChanges.count,
                averageNextTemperatureChange: average(tempChanges),
                averageNextBreadthChange: average(breadthChanges),
                description: description
            )
        }

        return [
            result(id: "amount-trillion", name: "成交额破万亿", predicate: { $0.totalAmount >= 1_000_000_000_000 }, description: "统计成交额破万亿后的下一条记录温度和上涨家数变化。"),
            result(id: "broad-strong", name: "上涨超4000家", predicate: { $0.advancers >= 4000 }, description: "统计普涨日后市场宽度是否延续。"),
            result(id: "limit-hot", name: "涨停超80家", predicate: { $0.limitUpCount >= 80 }, description: "统计短线情绪高位后的下一条记录变化。"),
            result(id: "weak-breadth", name: "下跌超4000家", predicate: { $0.decliners >= 4000 }, description: "统计普跌日后的温度修复或继续走弱。"),
        ]
    }

    private func fetchGlobalMarkets() async -> [GlobalMarketQuote] {
        let indices: [(String, String, String, String)] = [
            ("dji", "道琼斯", "美股", "100.DJIA"),
            ("spx", "标普500", "美股", "100.SPX"),
            ("ndx", "纳斯达克", "美股", "100.NDX"),
            ("hsi", "恒生指数", "港股", "100.HSI"),
            ("hstech", "恒生科技", "港股", "124.HSTECH"),
            ("gold", "COMEX黄金", "商品", "101.GC00Y"),
            ("silver", "COMEX白银", "商品", "101.SI00Y"),
            ("xauusd", "伦敦金现", "商品", "119.XAUUSD"),
            ("xagusd", "伦敦银现", "商品", "119.XAGUSD"),
            ("wti", "WTI原油", "商品", "102.CL00Y"),
            ("brent", "布伦特原油", "商品", "102.B00Y"),
            ("lme-copper", "LME铜", "小金属", "113.CAD"),
            ("lme-aluminum", "LME铝", "小金属", "113.AHD"),
            ("lme-zinc", "LME锌", "小金属", "113.ZSD"),
            ("lme-nickel", "LME镍", "小金属", "113.NID"),
            ("lme-tin", "LME锡", "小金属", "113.SND"),
            ("tungsten", "钨铁现货", "钨/小金属", "142.WFER"),
            ("tungsten-apt", "APT钨", "钨/小金属", "142.APT"),
            ("molybdenum", "钼铁", "小金属", "142.MOFER"),
            ("magnesium", "镁锭", "小金属", "142.MGIN"),
            ("cobalt", "电解钴", "小金属", "142.COEL"),
            ("lithium", "碳酸锂", "小金属/新能源", "142.LICC995"),
            ("rareearth", "稀土镨钕", "小金属/稀土", "142.PRND"),
            ("si-metal", "工业硅", "小金属", "142.SIMT441"),
        ]
        var quotes: [GlobalMarketQuote] = []
        for item in indices {
            if let quote = await fetchGlobalMarketQuote(id: item.0, fallbackName: item.1, region: item.2, secid: item.3) {
                quotes.append(quote)
            }
        }
        return quotes
    }

    private func fetchGlobalHistories() async -> [GlobalMarketHistory] {
        let indices: [(String, String, String, String)] = [
            ("dji", "道琼斯", "美股", "100.DJIA"),
            ("spx", "标普500", "美股", "100.SPX"),
            ("ndx", "纳斯达克", "美股", "100.NDX"),
            ("hsi", "恒生指数", "港股", "100.HSI"),
            ("hstech", "恒生科技", "港股", "124.HSTECH"),
            ("gold", "COMEX黄金", "商品", "101.GC00Y"),
            ("silver", "COMEX白银", "商品", "101.SI00Y"),
            ("wti", "WTI原油", "商品", "102.CL00Y"),
            ("lme-copper", "LME铜", "小金属", "113.CAD"),
            ("lme-aluminum", "LME铝", "小金属", "113.AHD"),
            ("tungsten", "钨铁现货", "钨/小金属", "142.WFER"),
            ("tungsten-apt", "APT钨", "钨/小金属", "142.APT"),
            ("molybdenum", "钼铁", "小金属", "142.MOFER"),
            ("lithium", "碳酸锂", "小金属/新能源", "142.LICC995"),
            ("rareearth", "稀土镨钕", "小金属/稀土", "142.PRND"),
            ("si-metal", "工业硅", "小金属", "142.SIMT441"),
        ]
        var histories: [GlobalMarketHistory] = []
        for item in indices {
            let lines = await fetchEastMoneyIndexDailyKLines(secid: item.3)
            let closes = lines.map(\.close)
            let points = lines.map { MarketTurnoverPoint(date: $0.date, amount: $0.close) }
            let change: Double?
            if let first = closes.first, let last = closes.last, first > 0 {
                change = (last - first) / first * 100
            } else {
                change = nil
            }
            histories.append(GlobalMarketHistory(
                id: item.0,
                name: item.1,
                region: item.2,
                points: points,
                changePct30d: change,
                volatility: dailyVolatility(closes)
            ))
        }
        return histories
    }

    private func fetchGlobalMarketQuote(id: String, fallbackName: String, region: String, secid: String) async -> GlobalMarketQuote? {
        do {
            return try await withRetry(maxRetries: 1) {
                var comps = URLComponents(string: "https://push2delay.eastmoney.com/api/qt/stock/get")!
                comps.queryItems = [
                    URLQueryItem(name: "secid", value: secid),
                    URLQueryItem(name: "fields", value: "f43,f57,f58,f59,f60,f170"),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://quote.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneyGlobalQuoteResponse.self, from: data)
                return resp.toQuote(id: id, fallbackName: fallbackName, region: region)
            }
        } catch {
            print("[SB] global quote error: \(secid) \(error)")
            return nil
        }
    }

    private func fetchShortTermEmotion() async -> ShortTermEmotion? {
        for date in recentTradeDateStrings(limit: 8) {
            async let limitUpPool = fetchLimitPool(endpoint: "getTopicZTPool", date: date, sort: "fbt:asc")
            async let brokenPool = fetchLimitPool(endpoint: "getTopicZBPool", date: date, sort: "fbt:asc")
            async let limitDownPool = fetchLimitPool(endpoint: "getTopicDTPool", date: date, sort: "fund:asc")
            async let yesterdayPool = fetchLimitPool(endpoint: "getYesterdayZTPool", date: date, sort: "zs:desc")
            let limitUps = await limitUpPool
            if limitUps.isEmpty {
                continue
            }
            let brokens = await brokenPool
            let limitDowns = await limitDownPool
            let yesterdays = await yesterdayPool
            return buildShortTermEmotion(
                date: date,
                limitUps: limitUps,
                brokens: brokens,
                limitDowns: limitDowns,
                yesterdays: yesterdays
            )
        }
        return nil
    }

    private func fetchLimitPool(endpoint: String, date: String, sort: String) async -> [EastMoneyLimitPoolItem] {
        do {
            return try await withRetry(maxRetries: 1) {
                var comps = URLComponents(string: "\(self.eastMoneyLimitBase)/\(endpoint)")!
                comps.queryItems = [
                    URLQueryItem(name: "ut", value: self.eastMoneyLimitToken),
                    URLQueryItem(name: "dpt", value: "wz.ztzt"),
                    URLQueryItem(name: "Pageindex", value: "0"),
                    URLQueryItem(name: "pagesize", value: "10000"),
                    URLQueryItem(name: "sort", value: sort),
                    URLQueryItem(name: "date", value: date),
                ]
                guard let url = comps.url else { throw URLError(.badURL) }
                var req = URLRequest(url: url)
                req.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
                req.setValue("https://quote.eastmoney.com/", forHTTPHeaderField: "Referer")
                let (data, _) = try await self.searchSession.data(for: req)
                let resp = try JSONDecoder().decode(EastMoneyLimitPoolResponse.self, from: data)
                return resp.data?.pool ?? []
            }
        } catch {
            print("[SB] limit pool error: \(endpoint) \(date) \(error)")
            return []
        }
    }

    private func buildShortTermEmotion(
        date: String,
        limitUps: [EastMoneyLimitPoolItem],
        brokens: [EastMoneyLimitPoolItem],
        limitDowns: [EastMoneyLimitPoolItem],
        yesterdays: [EastMoneyLimitPoolItem]
    ) -> ShortTermEmotion {
        let boards = limitUps.map { max($0.lbc ?? 1, 1) }
        let consecutive = boards.filter { $0 >= 2 }
        var tierCounts: [Int: Int] = [:]
        for board in consecutive {
            tierCounts[min(board, 5), default: 0] += 1
        }
        let ladder = tierCounts.keys.sorted().map { board in
            LimitUpTier(boards: board, count: tierCounts[board] ?? 0, isPlus: board >= 5)
        }
        let stocks = limitUps
            .compactMap { item -> LimitUpStock? in
                let boards = max(item.lbc ?? 1, 1)
                guard boards >= 2, let code = item.c, let name = item.n else { return nil }
                return LimitUpStock(
                    id: code,
                    code: code,
                    name: name,
                    boards: boards,
                    price: (item.p ?? 0) / 1000,
                    changePct: item.zdp ?? 0,
                    amount: item.amount,
                    floatMarketCap: item.ltsz,
                    industry: item.hybk ?? ""
                )
            }
            .sorted {
                if $0.boards != $1.boards { return $0.boards > $1.boards }
                return ($0.amount ?? 0) > ($1.amount ?? 0)
            }
        let attempts = limitUps.count + brokens.count
        let sealRate = attempts > 0 ? Double(limitUps.count) / Double(attempts) : nil
        let breakRate = attempts > 0 ? Double(brokens.count) / Double(attempts) : nil
        let promotionRate = yesterdays.isEmpty ? nil : Double(consecutive.count) / Double(yesterdays.count)
        return ShortTermEmotion(
            date: formatTradeDate(date),
            limitUpCount: limitUps.count,
            limitDownCount: limitDowns.count,
            brokenLimitCount: brokens.count,
            yesterdayLimitUpCount: yesterdays.count,
            maxBoards: boards.max() ?? 0,
            consecutiveLimitUpCount: consecutive.count,
            sealRate: sealRate,
            breakRate: breakRate,
            promotionRate: promotionRate,
            ladder: ladder,
            consecutiveStocks: stocks
        )
    }

    private func recentTradeDateStrings(limit: Int) -> [String] {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
        formatter.dateFormat = "yyyyMMdd"
        let calendar = Calendar(identifier: .gregorian)
        let today = Date()
        return (0..<limit).compactMap {
            calendar.date(byAdding: .day, value: -$0, to: today).map { formatter.string(from: $0) }
        }
    }

    private func formatTradeDate(_ raw: String) -> String {
        guard raw.count == 8 else { return raw }
        let year = raw.prefix(4)
        let monthStart = raw.index(raw.startIndex, offsetBy: 4)
        let dayStart = raw.index(raw.startIndex, offsetBy: 6)
        return "\(year)-\(raw[monthStart..<dayStart])-\(raw[dayStart...])"
    }

    private func buildVolumeHistory(sh: [IndexDailyKLine], sz: [IndexDailyKLine]) -> MarketVolumeHistory? {
        let shVolumeMap = Dictionary(uniqueKeysWithValues: sh.map { ($0.date, $0.volume) })
        let szVolumeMap = Dictionary(uniqueKeysWithValues: sz.map { ($0.date, $0.volume) })
        let shAmountMap = Dictionary(uniqueKeysWithValues: sh.map { ($0.date, $0.amount) })
        let szAmountMap = Dictionary(uniqueKeysWithValues: sz.map { ($0.date, $0.amount) })
        let dates = Array(Set(shVolumeMap.keys).intersection(szVolumeMap.keys)).sorted()
        let combined = dates.compactMap { date -> (date: String, volume: Double, amount: Double?)? in
            guard let shVol = shVolumeMap[date], let szVol = szVolumeMap[date] else { return nil }
            let shAmount = shAmountMap[date] ?? 0
            let szAmount = szAmountMap[date] ?? 0
            let amount = shAmount > 0 && szAmount > 0 ? shAmount + szAmount : nil
            return (date: date, volume: shVol + szVol, amount: amount)
        }
        guard let latest = combined.last else { return nil }
        let prior = combined.dropLast()
        let priorVolumes = prior.map(\.volume)
        let amountHistory = combined.compactMap { point -> MarketTurnoverPoint? in
            guard let amount = point.amount, amount > 0 else { return nil }
            return MarketTurnoverPoint(date: point.date, amount: amount)
        }
        let priorAmounts = amountHistory.dropLast().map(\.amount)
        let previous = prior.last
        let previousAmount = amountHistory.dropLast().last?.amount
        let average5 = average(Array(priorVolumes.suffix(5)))
        let average20 = average(Array(priorVolumes.suffix(20)))
        let averageAmount5 = average(Array(priorAmounts.suffix(5)))
        return MarketVolumeHistory(
            currentVolume: latest.volume,
            previousVolume: previous?.volume,
            averageVolume5d: average5,
            averageVolume20d: average20,
            currentAmount: latest.amount,
            previousAmount: previousAmount,
            averageAmount5d: averageAmount5,
            amountHistory: Array(amountHistory.suffix(20))
        )
    }

    private func average(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    private func median(_ values: [Double]) -> Double? {
        let sorted = values.sorted()
        guard !sorted.isEmpty else { return nil }
        let mid = sorted.count / 2
        if sorted.count % 2 == 0 {
            return (sorted[mid - 1] + sorted[mid]) / 2
        }
        return sorted[mid]
    }

    private func dailyVolatility(_ closes: [Double]) -> Double? {
        guard closes.count >= 3 else { return nil }
        let returns = zip(closes.dropFirst(), closes.dropLast()).compactMap { current, previous -> Double? in
            guard previous > 0 else { return nil }
            return (current - previous) / previous * 100
        }
        guard returns.count >= 2 else { return nil }
        let avg = returns.reduce(0, +) / Double(returns.count)
        let variance = returns.map { pow($0 - avg, 2) }.reduce(0, +) / Double(returns.count)
        return sqrt(variance)
    }

    // MARK: - Search (EastMoney)

    func searchStocks(query: String) async throws -> [StockSearchResult] {
        try await withRetry(maxRetries: maxRetries) {
            let ts = Int(Date().timeIntervalSince1970 * 1000)
            var comps = URLComponents(string: self.searchBase)!
            comps.queryItems = [
                URLQueryItem(name: "input", value: query),
                URLQueryItem(name: "type", value: "14"),
                URLQueryItem(name: "token", value: "D43BF722C8E33BDC906FB84D85E326E8"),
                URLQueryItem(name: "count", value: "10"),
                URLQueryItem(name: "_", value: "\(ts)"),
            ]
            let (data, _) = try await self.searchSession.data(from: comps.url!)
            let decoder = JSONDecoder()
            let resp = try decoder.decode(StockSearchResponse.self, from: data)
            return resp.toResults()
        }
    }

    private func withRetry<T>(maxRetries: Int, operation: () async throws -> T) async throws -> T {
        var lastError: Error?
        for attempt in 0..<maxRetries {
            do {
                return try await operation()
            } catch {
                lastError = error
                if attempt < maxRetries - 1 {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                }
            }
        }
        throw lastError ?? URLError(.unknown)
    }
}

// MARK: - Tencent Minute Response (for trend only)

struct TencentMinuteResponse: Decodable {
    let data: [String: StockData]?

    struct StockData: Decodable {
        let data: MinuteData?

        struct MinuteData: Decodable {
            let data: [String]?
        }
    }

    func toTrendPoints() -> [TrendPoint] {
        guard let lines = data?.values.first?.data?.data else { return [] }
        let today = Calendar.current.dateComponents([.year, .month, .day], from: Date())

        return lines.compactMap { line in
            let parts = line.components(separatedBy: " ")
            guard parts.count >= 2,
                  let hour = Int(parts[0].prefix(2)),
                  let minute = Int(parts[0].suffix(2)),
                  let price = Double(parts[1]) else { return nil }

            var dc = today
            dc.hour = hour
            dc.minute = minute
            dc.second = 0
            guard let time = Calendar.current.date(from: dc) else { return nil }

            return TrendPoint(time: time, price: price, avgPrice: price, volume: 0, amount: 0)
        }
    }
}

struct TencentDailyKLineResponse: Decodable {
    let data: [String: StockData]?

    struct StockData: Decodable {
        let day: [[String]]?
        let zhishu: [String]?
    }

    func lines(for code: String) -> [IndexDailyKLine] {
        guard let rows = data?[code]?.day else { return [] }
        return rows.compactMap { row in
            guard row.count >= 6,
                  let open = Double(row[1]),
                  let close = Double(row[2]),
                  let high = Double(row[3]),
                  let low = Double(row[4]),
                  let volume = Double(row[5]) else { return nil }
            return IndexDailyKLine(
                date: row[0],
                open: open,
                close: close,
                high: high,
                low: low,
                volume: volume,
                amount: 0
            )
        }
    }

    func breadthSnapshot(for code: String) -> MarketBreadthSnapshot? {
        guard let values = data?[code]?.zhishu,
              values.count >= 6,
              let advancers = Int(values[2]),
              let unchanged = Int(values[3]),
              let decliners = Int(values[4]) else { return nil }
        return MarketBreadthSnapshot(
            advancers: advancers,
            decliners: decliners,
            unchanged: unchanged
        )
    }
}

// MARK: - Search Models

struct StockSearchResult: Identifiable {
    let id = UUID()
    let code: String
    let name: String
    let market: String
    let secid: String
}

struct StockSearchResponse: Decodable {
    struct CodeTable: Decodable {
        struct DataItem: Decodable {
            let Code: String?
            let Name: String?
            let MktNum: String?
            let SecurityCode: String?
        }
        let Data: [DataItem]?
    }
    let QuotationCodeTable: CodeTable?

    func toResults() -> [StockSearchResult] {
        guard let items = QuotationCodeTable?.Data else { return [] }
        return items.compactMap { item in
            guard let code = item.Code, let name = item.Name else { return nil }
            let market = item.MktNum == "1" ? "sh" : "sz"
            let secid = "\(item.MktNum ?? "1").\(code)"
            return StockSearchResult(code: code, name: name, market: market, secid: secid)
        }
    }
}

struct EastMoneySectorResponse: Decodable {
    let data: ResponseData?

    struct ResponseData: Decodable {
        let diff: [Item]?
    }

    struct Item: Decodable {
        let f12: String?
        let f14: String?
        let f3: Double?
        let f6: Double?
        let f62: Double?
        let f109: Double?
        let f127: Double?
        let f164: Double?
        let f104: Int?
        let f105: Int?
        let f106: Int?
        let f128: String?
        let f136: Double?
    }

    func toSectorQuotes() -> [SectorQuote] {
        guard let items = data?.diff else { return [] }
        return items.compactMap { item in
            guard let code = item.f12,
                  let name = item.f14 else { return nil }
            return SectorQuote(
                id: code,
                name: name,
                changePct: item.f3 ?? 0,
                fiveDayChangePct: item.f109,
                tenDayChangePct: item.f127,
                amount: item.f6 ?? 0,
                mainNetInflow: item.f62,
                fiveDayMainNetInflow: item.f164,
                leadingStockName: item.f128,
                leadingStockChangePct: item.f136,
                advancers: item.f104,
                decliners: item.f105,
                unchanged: item.f106
            )
        }
    }
}

struct EastMoneyBreadthResponse: Decodable {
    let data: ResponseData?

    struct ResponseData: Decodable {
        let diff: [Item]?
    }

    struct Item: Decodable {
        let f104: Int?
        let f105: Int?
        let f106: Int?
    }

    func toSnapshot() -> MarketBreadthSnapshot? {
        guard let items = data?.diff, !items.isEmpty else { return nil }
        let advancers = items.compactMap(\.f104).reduce(0, +)
        let decliners = items.compactMap(\.f105).reduce(0, +)
        let unchanged = items.compactMap(\.f106).reduce(0, +)
        guard advancers + decliners + unchanged > 0 else { return nil }
        return MarketBreadthSnapshot(
            advancers: advancers,
            decliners: decliners,
            unchanged: unchanged
        )
    }
}

struct EastMoneyKLineResponse: Decodable {
    let data: ResponseData?

    struct ResponseData: Decodable {
        let klines: [String]?
    }

    func toLines() -> [IndexDailyKLine] {
        guard let klines = data?.klines else { return [] }
        return klines.compactMap { line in
            let fields = line.components(separatedBy: ",")
            guard fields.count >= 7,
                  let open = Double(fields[1]),
                  let close = Double(fields[2]),
                  let high = Double(fields[3]),
                  let low = Double(fields[4]),
                  let volume = Double(fields[5]),
                  let amount = Double(fields[6]) else { return nil }
            return IndexDailyKLine(
                date: fields[0],
                open: open,
                close: close,
                high: high,
                low: low,
                volume: volume,
                amount: amount
            )
        }
    }
}

struct StockDetailQuoteSnapshot {
    let name: String
    let price: Double?
    let changePct: Double?
    let volumeRatio: Double?
    let amount: Double?
    let industry: String
    let concepts: [String]
}

struct EastMoneyStockSnapshotResponse: Decodable {
    let data: Item?

    struct Item: Decodable {
        let f43: LossyDouble?
        let f57: String?
        let f58: String?
        let f59: Int?
        let f170: LossyDouble?
        let f48: LossyDouble?
        let f50: LossyDouble?
        let f62: LossyDouble?
        let f100: String?
    }

    func toSnapshot(fallback: StockConfig) -> StockDetailQuoteSnapshot? {
        guard let data else { return nil }
        let decimal = data.f59 ?? 2
        let divisor = pow(10.0, Double(decimal))
        let price = data.f43?.value.map { $0 / divisor }
        let changePct = data.f170?.value.map { $0 / 100 }
        return StockDetailQuoteSnapshot(
            name: data.f58 ?? fallback.name,
            price: price,
            changePct: changePct,
            volumeRatio: data.f50?.value,
            amount: data.f48?.value,
            industry: data.f100 ?? "",
            concepts: []
        )
    }
}

struct EastMoneyStockKLineResponse: Decodable {
    let data: ResponseData?

    struct ResponseData: Decodable {
        let klines: [String]?
    }

    func toStockPoints() -> [StockHistoryPoint] {
        guard let klines = data?.klines else { return [] }
        return klines.compactMap { line in
            let fields = line.components(separatedBy: ",")
            guard fields.count >= 9,
                  let close = Double(fields[2]) else { return nil }
            return StockHistoryPoint(
                date: fields[0],
                close: close,
                changePct: Double(fields[8]),
                amount: fields.count > 6 ? Double(fields[6]) : nil
            )
        }
    }
}

struct EastMoneyGenericInfoResponse: Decodable {
    let result: ResultNode?

    struct ResultNode: Decodable {
        let data: [InfoItem]?
    }

    struct InfoItem: Decodable {
        let TITLE: String?
        let title: String?
        let NOTICE_TITLE: String?
        let REPORT_TITLE: String?
        let SECURITY_NAME_ABBR: String?
        let SOURCE: String?
        let source: String?
        let NOTICE_DATE: String?
        let PUBLISH_DATE: String?
        let REPORT_DATE: String?
        let url: String?
        let URL: String?
    }

    func toItems(fallbackSource: String) -> [ResearchItem] {
        let rows = result?.data ?? []
        return rows.compactMap { (item: InfoItem) -> ResearchItem? in
            let title = item.TITLE ?? item.title ?? item.NOTICE_TITLE ?? item.REPORT_TITLE
            guard let title, !title.isEmpty else { return nil }
            let source = item.SOURCE ?? item.source ?? item.SECURITY_NAME_ABBR ?? fallbackSource
            let date = item.NOTICE_DATE ?? item.PUBLISH_DATE ?? item.REPORT_DATE ?? ""
            return ResearchItem(
                id: "\(fallbackSource)-\(title)-\(date)",
                title: title,
                source: source,
                date: EastMoneyService.trimDate(date),
                url: item.URL ?? item.url
            )
        }
    }
}

struct EastMoneyTurnoverResponse: Decodable {
    let data: ResponseData?

    struct ResponseData: Decodable {
        let diff: [Item]?
    }

    struct Item: Decodable {
        let f12: String?
        let f14: String?
        let f2: LossyDouble?
        let f3: LossyDouble?
        let f6: LossyDouble?
        let f20: LossyDouble?
        let f21: LossyDouble?
        let f100: String?
    }

    func toStocks() -> [TurnoverStock] {
        guard let items = data?.diff else { return [] }
        return items.compactMap { item in
            guard let code = item.f12, let name = item.f14 else { return nil }
            return TurnoverStock(
                id: code,
                code: code,
                name: name,
                price: item.f2?.value ?? 0,
                changePct: item.f3?.value ?? 0,
                amount: item.f6?.value ?? 0,
                marketCap: item.f20?.value,
                floatMarketCap: item.f21?.value,
                industry: item.f100 ?? ""
            )
        }
    }
}

struct LossyDouble: Decodable {
    let value: Double?

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            value = nil
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self), let double = Double(string) {
            value = double
        } else {
            value = nil
        }
    }
}

struct EastMoneyGlobalQuoteResponse: Decodable {
    let data: Item?

    struct Item: Decodable {
        let f43: Double?
        let f58: String?
        let f59: Int?
        let f170: Double?
    }

    func toQuote(id: String, fallbackName: String, region: String) -> GlobalMarketQuote? {
        guard let data else { return nil }
        let decimal = data.f59 ?? 2
        let divisor = pow(10.0, Double(decimal))
        let price = data.f43.map { $0 / divisor }
        let changePct = data.f170.map { $0 / 100 }
        return GlobalMarketQuote(
            id: id,
            name: data.f58 ?? fallbackName,
            region: region,
            price: price,
            changePct: changePct
        )
    }
}

struct EastMoneyETFQuoteResponse: Decodable {
    let data: Item?

    struct Item: Decodable {
        let f43: Double?
        let f57: String?
        let f58: String?
        let f59: Int?
        let f170: Double?
        let f6: Double?
    }

    func toQuote(secid: String) -> ETFQuote? {
        guard let data else { return nil }
        let decimal = data.f59 ?? 3
        let divisor = pow(10.0, Double(decimal))
        let price = data.f43.map { $0 / divisor } ?? 0
        let changePct = data.f170.map { $0 / 100 } ?? 0
        return ETFQuote(
            id: secid,
            code: data.f57 ?? secid,
            name: data.f58 ?? secid,
            price: price,
            changePct: changePct,
            amount: data.f6 ?? 0,
            sharesChangeWan: nil,
            netInflowYuan: nil,
            isKeyBroad: Self.isKeyBroadETF(name: data.f58, code: data.f57)
        )
    }
}

private let keyBroadETFCodeList: Set<String> = [
    "510300", "510500", "159915", "588000",
    "510050", "510180", "159919", "560050",
    "510330", "561300", "588200", "159949"
]

extension EastMoneyETFQuoteResponse {
    fileprivate static func isKeyBroadETF(name: String?, code: String?) -> Bool {
        if let c = code, keyBroadETFCodeList.contains(c) { return true }
        guard let n = name else { return false }
        return n.contains("沪深300") || n.contains("中证500") || n.contains("中证1000")
            || n.contains("上证50") || n.contains("上证180") || n.contains("创业板")
            || n.contains("科创50") || n.contains("科创100")
    }
}

struct YahooQuoteResponse: Decodable {
    let quoteResponse: QuoteResponse

    struct QuoteResponse: Decodable {
        let result: [Item]
    }

    struct Item: Decodable {
        let symbol: String?
        let shortName: String?
        let regularMarketPrice: Double?
        let regularMarketChangePercent: Double?
        let regularMarketVolume: Double?
    }

    func toETFQuote(symbol: String, fallbackName: String) -> ETFQuote? {
        guard let item = quoteResponse.result.first else { return nil }
        return ETFQuote(
            id: item.symbol ?? symbol,
            code: item.symbol ?? symbol,
            name: item.shortName ?? fallbackName,
            price: item.regularMarketPrice ?? 0,
            changePct: item.regularMarketChangePercent ?? 0,
            amount: item.regularMarketVolume ?? 0,
            sharesChangeWan: nil,
            netInflowYuan: nil,
            isKeyBroad: false
        )
    }
}

struct NasdaqQuoteInfoResponse: Decodable {
    let data: DataNode?

    struct DataNode: Decodable {
        let symbol: String?
        let companyName: String?
        let primaryData: PrimaryData?
    }

    struct PrimaryData: Decodable {
        let lastSalePrice: String?
        let percentageChange: String?
        let volume: String?
    }

    func toETFQuote(symbol: String, fallbackName: String) -> ETFQuote? {
        guard let data, let primary = data.primaryData else { return nil }
        return ETFQuote(
            id: data.symbol ?? symbol,
            code: data.symbol ?? symbol,
            name: data.companyName ?? fallbackName,
            price: EastMoneyService.parseNasdaqNumber(primary.lastSalePrice),
            changePct: EastMoneyService.parseNasdaqNumber(primary.percentageChange),
            amount: EastMoneyService.parseNasdaqNumber(primary.volume),
            sharesChangeWan: nil,
            netInflowYuan: nil,
            isKeyBroad: false
        )
    }
}

struct NasdaqHistoricalResponse: Decodable {
    let data: DataNode?

    struct DataNode: Decodable {
        let tradesTable: TradesTable?
    }

    struct TradesTable: Decodable {
        let rows: [Row]?
    }

    struct Row: Decodable {
        let date: String?
        let close: String?
    }

    func toPoints() -> [MarketTurnoverPoint] {
        let rows = data?.tradesTable?.rows ?? []
        return rows.compactMap { (row: Row) -> MarketTurnoverPoint? in
            guard let date = row.date else { return nil }
            let value = EastMoneyService.parseNasdaqNumber(row.close)
            guard value > 0 else { return nil }
            return MarketTurnoverPoint(date: date, amount: value)
        }
        .reversed()
    }
}

enum StockBarModuleBridge {
    static func parseNasdaqNumber(_ raw: String?) -> Double {
        guard let raw else { return 0 }
        let cleaned = raw
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: "%", with: "")
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "+", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return Double(cleaned) ?? 0
    }

    static func trimDate(_ raw: String) -> String {
        if raw.count >= 10 {
            return String(raw.prefix(10))
        }
        return raw
    }
}

private func parseNasdaqNumber(_ raw: String?) -> Double {
    StockBarModuleBridge.parseNasdaqNumber(raw)
}

extension EastMoneyService {
    nonisolated static func parseNasdaqNumber(_ raw: String?) -> Double {
        StockBarModuleBridge.parseNasdaqNumber(raw)
    }
    nonisolated static func trimDate(_ raw: String) -> String {
        StockBarModuleBridge.trimDate(raw)
    }
}

private func trimDate(_ raw: String) -> String {
    StockBarModuleBridge.trimDate(raw)
}

private func optionalPctText(_ value: Double?) -> String {
    guard let value else { return "--" }
    return String(format: "%+.2f%%", value)
}

private func formatTradeDateForDisplay(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
    formatter.dateFormat = "yyyy-MM-dd HH:mm"
    return formatter.string(from: date)
}

struct EastMoneyFastNewsResponse: Decodable {
    let data: DataNode?

    struct DataNode: Decodable {
        let fastNewsList: [Item]?
        let list: [Item]?
    }

    struct Item: Decodable {
        let code: String?
        let title: String?
        let showTime: String?
        let url: String?
        let source: String?
    }

    func toItems() -> [ResearchItem] {
        let raw = data?.fastNewsList ?? data?.list ?? []
        return raw.compactMap { item in
            guard let title = item.title, !title.isEmpty else { return nil }
            return ResearchItem(
                id: item.code ?? UUID().uuidString,
                title: title,
                source: item.source ?? "东方财富",
                date: item.showTime ?? "",
                url: item.url
            )
        }
    }
}

struct EastMoneyFundamentalResponse: Decodable {
    let data: Item?

    struct Item: Decodable {
        let f57: String?
        let f58: String?
        let f100: String?
        let f113: LossyDouble?
        let f114: LossyDouble?
        let f162: LossyDouble?
        let f167: LossyDouble?
        let f168: LossyDouble?
    }

    func toFundamental(fallback: StockConfig) -> StockFundamental? {
        guard let data else { return nil }
        return StockFundamental(
            id: fallback.code,
            code: data.f57 ?? fallback.code,
            name: data.f58 ?? fallback.name,
            pe: data.f162?.value,
            pb: data.f167?.value,
            ps: data.f168?.value,
            roe: data.f113?.value,
            revenueGrowth: data.f114?.value,
            profitGrowth: nil,
            industry: data.f100 ?? ""
        )
    }
}

struct EastMoneyLimitPoolResponse: Decodable {
    let data: ResponseData?

    struct ResponseData: Decodable {
        let pool: [EastMoneyLimitPoolItem]?
    }
}

struct EastMoneyLimitPoolItem: Decodable {
    let c: String?
    let n: String?
    let p: Double?
    let amount: Double?
    let ltsz: Double?
    let hybk: String?
    let zdp: Double?
    let lbc: Int?
}

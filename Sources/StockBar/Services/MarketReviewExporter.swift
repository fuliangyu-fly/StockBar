import Foundation

enum MarketReviewExporter {
    static func export(
        analysis: MarketAnalysis,
        history: MarketHistoryPayload,
        quotes: [StockQuote]
    ) -> URL? {
        let reports = AppStoragePaths.reportsDirectory
        let day = dayString(Date())
        let url = reports.appendingPathComponent("market-review-\(day).md")
        let text = markdown(day: day, analysis: analysis, history: history, quotes: quotes)
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            exportIndex(reports: reports, history: history)
            return url
        } catch {
            print("[StockBar] 复盘导出失败: \(error)")
            return nil
        }
    }

    private static func exportIndex(reports: URL, history: MarketHistoryPayload) {
        let files = ((try? FileManager.default.contentsOfDirectory(at: reports, includingPropertiesForKeys: [.contentModificationDateKey])) ?? [])
            .filter { $0.pathExtension.lowercased() == "md" && $0.lastPathComponent != "index.md" }
            .sorted {
                let l = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                let r = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                return l > r
            }
        var lines: [String] = []
        lines.append("# StockBar 复盘索引")
        lines.append("")
        lines.append("更新时间：\(timestampString(Date()))")
        lines.append("")
        lines.append("## 最近复盘")
        lines.append("")
        if files.isEmpty {
            lines.append("- 暂无复盘文件。")
        } else {
            for file in files.prefix(20) {
                lines.append("- [\(file.lastPathComponent)](\(file.lastPathComponent))")
            }
        }
        lines.append("")
        lines.append("## 最近市场记录")
        lines.append("")
        lines.append("| 日期 | 成交额 | 上涨 | 下跌 | 涨停 | 跌停 | 温度 | 强势方向 |")
        lines.append("| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |")
        for record in history.daily.suffix(20).reversed() {
            lines.append("| \(record.date) | \(formatAmount(record.totalAmount)) | \(record.advancers) | \(record.decliners) | \(record.limitUpCount) | \(record.limitDownCount) | \(record.temperature) | \(record.topSectors.joined(separator: "、")) |")
        }
        lines.append("")
        try? lines.joined(separator: "\n").write(to: reports.appendingPathComponent("index.md"), atomically: true, encoding: .utf8)
    }

    private static func markdown(
        day: String,
        analysis: MarketAnalysis,
        history: MarketHistoryPayload,
        quotes: [StockQuote]
    ) -> String {
        var lines: [String] = []
        lines.append("# StockBar 大盘复盘 \(day)")
        lines.append("")
        lines.append("生成时间：\(timestampString(Date()))")
        lines.append("")
        lines.append("## 总览")
        lines.append("")
        lines.append("- 市场状态：\(analysis.marketStateLabel)")
        lines.append("- 市场温度：\(analysis.temperature)")
        lines.append("- 成交额：\(formatAmount(analysis.volume.totalAmount))")
        lines.append("- 涨跌家数：上涨 \(analysis.breadth.advancers)，下跌 \(analysis.breadth.decliners)，平盘 \(analysis.breadth.unchanged)")
        lines.append("- 涨跌停：涨停 \(analysis.shortTermEmotion.limitUpCount)，跌停 \(analysis.shortTermEmotion.limitDownCount)，炸板 \(analysis.shortTermEmotion.brokenLimitCount)")
        lines.append("- 全市场样本：\(analysis.distribution.sampleCount)，涨超 5%：\(analysis.distribution.upFivePctCount)，跌超 5%：\(analysis.distribution.downFivePctCount)，中位数：\(optionalPct(analysis.distribution.medianChangePct))")
        lines.append("")
        lines.append(analysis.aiStyleBriefing)
        lines.append("")
        lines.append("## 风险雷达")
        lines.append("")
        for signal in analysis.riskRadar {
            lines.append("- \(signal.title)：\(signal.detail)")
        }
        lines.append("")
        lines.append("## 宏观 / 跨市场")
        lines.append("")
        if analysis.macroIndicators.isEmpty {
            lines.append("- 暂无宏观和跨市场指标。")
        } else {
            lines.append("| 指标 | 值 | 涨跌幅 | 来源 |")
            lines.append("| --- | ---: | ---: | --- |")
            for item in analysis.macroIndicators.prefix(18) {
                lines.append("| \(item.name) | \(item.value) | \(optionalPct(item.changePct)) | \(item.source) |")
            }
        }
        lines.append("")
        lines.append("## 规则筛选")
        lines.append("")
        lines.append(stockTable(analysis.screenCandidates.prefix(12)))
        lines.append("")
        lines.append("## 规则验证")
        lines.append("")
        if analysis.ruleBacktests.isEmpty {
            lines.append("- 暂无规则验证记录。")
        } else {
            lines.append("| 规则 | 触发/样本 | 有效下条 | 平均温度变化 | 平均上涨家数变化 | 说明 |")
            lines.append("| --- | ---: | ---: | ---: | ---: | --- |")
            for item in analysis.ruleBacktests {
                lines.append("| \(item.name) | \(item.hitCount)/\(item.sampleCount) | \(item.nextSampleCount) | \(optionalSigned(item.averageNextTemperatureChange)) | \(optionalSigned(item.averageNextBreadthChange)) | \(item.description) |")
            }
        }
        lines.append("")
        lines.append("## 估值分布")
        lines.append("")
        let valuation = analysis.valuationOverview
        if valuation.sampleCount == 0 {
            lines.append("- 暂无估值分布样本。")
        } else {
            lines.append("- 样本：\(valuation.sampleCount)，状态：\(valuation.label)")
            lines.append("- PE 均值：\(optionalNumber(valuation.averagePE))，PB 均值：\(optionalNumber(valuation.averagePB))，PS 均值：\(optionalNumber(valuation.averagePS))")
            lines.append("- 低 PE：\(valuation.lowPECount)，高 PE：\(valuation.highPECount)，低 PB：\(valuation.lowPBCount)，高 PB：\(valuation.highPBCount)，增长为正：\(valuation.growthPositiveCount)")
        }
        lines.append("")
        lines.append("## 板块强度")
        lines.append("")
        lines.append("| 排名 | 板块 | 评分 | 今日 | 5日 | 资金 | 原因 |")
        lines.append("| --- | --- | ---: | ---: | ---: | ---: | --- |")
        for (idx, score) in analysis.sectorStrengthScores.prefix(12).enumerated() {
            lines.append("| \(idx + 1) | \(score.name) | \(score.score) | \(pct(score.changePct)) | \(optionalPct(score.fiveDayChangePct)) | \(formatAmount(score.mainNetInflow ?? 0)) | \(score.reasons.joined(separator: " / ")) |")
        }
        lines.append("")
        lines.append("## 板块详情")
        lines.append("")
        if analysis.sectorDetails.isEmpty {
            lines.append("- 暂无板块详情。")
        } else {
            lines.append("| 板块 | 类型 | 今日 | 5日 | 10日 | 成交额 | 主力净流 | 扩散 | 领涨 |")
            lines.append("| --- | --- | ---: | ---: | ---: | ---: | ---: | --- | --- |")
            for item in analysis.sectorDetails.prefix(16) {
                let leader = item.leadingStockName ?? "--"
                lines.append("| \(item.name) | \(item.kind) | \(pct(item.changePct)) | \(optionalPct(item.fiveDayChangePct)) | \(optionalPct(item.tenDayChangePct)) | \(formatAmount(item.amount)) | \(formatAmount(item.mainNetInflow ?? 0)) | \(item.breadthLabel) | \(leader) |")
            }
        }
        lines.append("")
        lines.append("## 板块强弱矩阵")
        lines.append("")
        if analysis.sectorMatrixRows.isEmpty {
            lines.append("- 暂无板块矩阵。")
        } else {
            lines.append("| 板块 | 类型 | 象限 | 评分 | 今日 | 5日 | 10日 | 资金 | 扩散 |")
            lines.append("| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | --- |")
            for item in analysis.sectorMatrixRows.prefix(16) {
                lines.append("| \(item.name) | \(item.kind) | \(item.quadrant) | \(item.score) | \(pct(item.changePct)) | \(optionalPct(item.fiveDayChangePct)) | \(optionalPct(item.tenDayChangePct)) | \(formatAmount(item.mainNetInflow ?? 0)) | \(item.breadthLabel) |")
            }
        }
        lines.append("")
        lines.append("## 全市场强弱")
        lines.append("")
        lines.append("### 强势个股")
        lines.append("")
        lines.append(stockTable(analysis.distribution.strongStocks.prefix(10)))
        lines.append("")
        lines.append("### 弱势个股")
        lines.append("")
        lines.append(stockTable(analysis.distribution.weakStocks.prefix(10)))
        lines.append("")
        lines.append("### 成交活跃")
        lines.append("")
        lines.append(stockTable(analysis.distribution.activeStocks.prefix(10)))
        lines.append("")
        lines.append("## ETF / 宽基")
        lines.append("")
        if analysis.broadETFs.isEmpty {
            lines.append("- 暂无 ETF 数据。")
        } else {
            lines.append("| 名称 | 价格 | 涨跌幅 | 成交额 |")
            lines.append("| --- | ---: | ---: | ---: |")
            for etf in analysis.broadETFs {
                lines.append("| \(etf.name) | \(String(format: "%.3f", etf.price)) | \(pct(etf.changePct)) | \(formatAmount(etf.amount)) |")
            }
        }
        lines.append("")
        lines.append("## 美股历史与板块")
        lines.append("")
        if analysis.globalHistories.filter({ $0.region == "美股" }).isEmpty {
            lines.append("- 暂无美股历史数据。")
        } else {
            lines.append("| 指数 | 近30日 | 日波动 |")
            lines.append("| --- | ---: | ---: |")
            for item in analysis.globalHistories.filter({ $0.region == "美股" }) {
                lines.append("| \(item.name) | \(optionalPct(item.changePct30d)) | \(optionalPct(item.volatility)) |")
            }
        }
        lines.append("")
        if !analysis.usSectors.isEmpty {
            lines.append("| 美股板块ETF | 当日 | 30日 | 日波动 | 成交额 |")
            lines.append("| --- | ---: | ---: | ---: | ---: |")
            for item in analysis.usSectors.sorted(by: { $0.changePct > $1.changePct }) {
                lines.append("| \(item.name) | \(pct(item.changePct)) | \(optionalPct(item.changePct30d)) | \(optionalPct(item.volatility)) | \(formatAmount(item.amount)) |")
            }
            lines.append("")
        }
        lines.append("## 新闻 / 事件")
        lines.append("")
        if analysis.news.isEmpty {
            lines.append("- 暂无新闻数据。")
        } else {
            for item in analysis.news.prefix(12) {
                lines.append("- \(item.date) [\(item.source)] \(item.title)")
            }
        }
        lines.append("")
        lines.append("## 资讯雷达")
        lines.append("")
        if analysis.newsRadar.isEmpty {
            lines.append("- 暂无分类资讯。")
        } else {
            for group in analysis.newsRadar.prefix(8) {
                lines.append("### \(group.name)")
                lines.append("")
                for item in group.items.prefix(6) {
                    lines.append("- \(item.date) [\(item.source)] \(item.title)")
                }
                lines.append("")
            }
        }
        lines.append("## 财务 / 估值")
        lines.append("")
        if analysis.fundamentals.isEmpty {
            lines.append("- 暂无估值数据。")
        } else {
            lines.append("| 股票 | 行业 | PE | PB | PS |")
            lines.append("| --- | --- | ---: | ---: | ---: |")
            for item in analysis.fundamentals {
                lines.append("| \(item.name) | \(item.industry) | \(optionalNumber(item.pe)) | \(optionalNumber(item.pb)) | \(optionalNumber(item.ps)) |")
            }
        }
        lines.append("")
        lines.append("## 自选研究摘要")
        lines.append("")
        if analysis.researchSummaries.isEmpty {
            lines.append("- 暂无研究摘要。")
        } else {
            for item in analysis.researchSummaries {
                lines.append("- \(item.summary)")
                lines.append("  - 看点：\(item.positives.joined(separator: " / "))")
                lines.append("  - 风险：\(item.risks.joined(separator: " / "))")
            }
        }
        lines.append("")
        lines.append("## 个股详情")
        lines.append("")
        if analysis.stockDetails.isEmpty {
            lines.append("- 暂无个股详情。")
        } else {
            lines.append("| 股票 | 行业 | 最新 | 当日 | 30日 | 成交额 | 主力净流 | 事件数 |")
            lines.append("| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |")
            for item in analysis.stockDetails {
                lines.append("| \(item.name) | \(item.industry) | \(optionalNumber(item.latestPrice)) | \(optionalPct(item.changePct)) | \(optionalPct(item.thirtyDayChangePct)) | \(formatAmount(item.amount ?? 0)) | \(formatAmount(item.mainNetInflow ?? 0)) | \(item.eventCount) |")
            }
        }
        lines.append("")
        lines.append("## 个股趋势 / 波动")
        lines.append("")
        if analysis.stockTechnicalMetrics.isEmpty {
            lines.append("- 暂无个股趋势指标。")
        } else {
            lines.append("| 股票 | 标签 | 30日 | 日波动 | 最大回撤 | 均成交额 |")
            lines.append("| --- | --- | ---: | ---: | ---: | ---: |")
            for item in analysis.stockTechnicalMetrics {
                lines.append("| \(item.name) | \(item.trendLabel) | \(optionalPct(item.change30d)) | \(optionalPct(item.volatility)) | \(optionalPct(item.maxDrawdown)) | \(formatAmount(item.averageAmount ?? 0)) |")
            }
        }
        lines.append("")
        lines.append("## 持仓分析")
        lines.append("")
        if analysis.portfolioSnapshots.isEmpty {
            lines.append("- 未配置持仓。")
        } else {
            lines.append("| 股票 | 行业 | 市值 | 成本 | 浮盈亏 | 收益率 | 权重 |")
            lines.append("| --- | --- | ---: | ---: | ---: | ---: | ---: |")
            for item in analysis.portfolioSnapshots {
                lines.append("| \(item.name) | \(item.industry) | \(formatAmount(item.marketValue)) | \(formatAmount(item.costValue)) | \(formatAmount(item.profit)) | \(optionalPct(item.profitPct)) | \(String(format: "%.1f%%", item.weightPct)) |")
            }
        }
        lines.append("")
        let portfolioRisk = analysis.portfolioRiskSummary
        if portfolioRisk.totalMarketValue > 0 {
            lines.append("### 持仓风险概览")
            lines.append("")
            lines.append("- 集中度：\(portfolioRisk.concentrationLabel)，单票最高：\(String(format: "%.1f%%", portfolioRisk.topWeightPct))")
            lines.append("- 最大行业：\(portfolioRisk.largestIndustry ?? "未分类")，权重：\(String(format: "%.1f%%", portfolioRisk.largestIndustryWeightPct))")
            lines.append("- 行业数：\(portfolioRisk.industryCount)，浮亏持仓数：\(portfolioRisk.negativePositionCount)")
            lines.append("")
        }
        lines.append("## 本地资料 / 研究记录")
        lines.append("")
        let coverage = analysis.researchCoverageSummary
        lines.append("- 数据目录：\(coverage.dataPath)")
        lines.append("- 资料覆盖：\(coverage.label)，资料 \(coverage.documentCount)，记录 \(coverage.noteCount)，已关联 \(coverage.linkedDocumentCount)，复盘 \(coverage.reportCount)")
        lines.append("")
        if analysis.localResearchDocuments.isEmpty {
            lines.append("- 暂无本地研报资料。")
        } else {
            for doc in analysis.localResearchDocuments.prefix(12) {
                lines.append("- \(doc.title)（\(doc.category)，\(doc.linkedName ?? "未关联")）")
            }
        }
        if !analysis.researchNotes.isEmpty {
            lines.append("")
            lines.append("### 最近记录")
            lines.append("")
            for note in analysis.researchNotes.prefix(8) {
                lines.append("- \(note.title)：\(note.preview)")
            }
        }
        lines.append("")
        lines.append("## 自选表现")
        lines.append("")
        lines.append("| 股票 | 最新价 | 涨跌幅 | 涨跌额 | 量比 |")
        lines.append("| --- | ---: | ---: | ---: | ---: |")
        for quote in quotes {
            lines.append("| \(quote.name) | \(String(format: "%.2f", quote.price)) | \(pct(quote.changePct)) | \(String(format: "%+.2f", quote.changeAmt)) | \(String(format: "%.2f", quote.volumeRatio)) |")
        }
        lines.append("")
        lines.append("## 盘中变化")
        lines.append("")
        if let first = history.intraday.first, let last = history.intraday.last {
            lines.append("- 快照数：\(history.intraday.count)")
            lines.append("- 温度变化：\(signed(last.temperature - first.temperature))")
            lines.append("- 上涨家数变化：\(signed(last.advancers - first.advancers))")
            lines.append("- 最新成交额：\(formatAmount(last.totalAmount))")
        } else {
            lines.append("- 盘中快照不足。")
        }
        lines.append("")
        lines.append("## 提醒记录")
        lines.append("")
        if history.alerts.isEmpty {
            lines.append("- 暂无提醒记录。")
        } else {
            for alert in history.alerts.suffix(20).reversed() {
                lines.append("- \(timestampString(alert.timestamp)) \(alert.title)：\(alert.detail)")
            }
        }
        lines.append("")
        lines.append("## 数据源")
        lines.append("")
        for status in analysis.sourceStatuses {
            lines.append("- \(status.name)：\(status.state.rawValue)，\(status.detail)")
        }
        lines.append("")
        lines.append("> 仅基于公开行情与规则聚合生成，不构成投资建议。")
        lines.append("")
        return lines.joined(separator: "\n")
    }

    private static func stockTable<S: Sequence>(_ stocks: S) -> String where S.Element == TurnoverStock {
        var lines = [
            "| 股票 | 涨跌幅 | 成交额 | 行业 |",
            "| --- | ---: | ---: | --- |",
        ]
        for stock in stocks {
            lines.append("| \(stock.name) | \(pct(stock.changePct)) | \(formatAmount(stock.amount)) | \(stock.industry) |")
        }
        if lines.count == 2 {
            lines.append("| -- | -- | -- | -- |")
        }
        return lines.joined(separator: "\n")
    }

    private static func dayString(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Asia/Shanghai")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    private static func timestampString(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Asia/Shanghai")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f.string(from: date)
    }

    private static func pct(_ value: Double) -> String {
        String(format: "%+.2f%%", value)
    }

    private static func optionalPct(_ value: Double?) -> String {
        guard let value else { return "--" }
        return pct(value)
    }

    private static func optionalNumber(_ value: Double?) -> String {
        guard let value else { return "--" }
        return String(format: "%.2f", value)
    }

    private static func optionalSigned(_ value: Double?) -> String {
        guard let value else { return "--" }
        return String(format: "%+.1f", value)
    }

    private static func formatAmount(_ value: Double) -> String {
        if value >= 1_000_000_000_000 {
            return String(format: "%.2f万亿 RMB", value / 1_000_000_000_000)
        }
        if value >= 100_000_000 {
            return String(format: "%.0f亿 RMB", value / 100_000_000)
        }
        if value >= 10_000 {
            return String(format: "%.0f万 RMB", value / 10_000)
        }
        return String(format: "%.0f RMB", value)
    }

    private static func signed(_ value: Int) -> String {
        String(format: "%+d", value)
    }
}

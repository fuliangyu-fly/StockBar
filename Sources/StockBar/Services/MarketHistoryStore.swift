import Foundation

struct IntradayMarketSnapshot: Codable, Identifiable {
    let id: String
    let timestamp: Date
    let totalAmount: Double
    let advancers: Int
    let decliners: Int
    let unchanged: Int
    let limitUpCount: Int
    let limitDownCount: Int
    let temperature: Int
    let topSectors: [String]
    let watchlistChanges: [String: Double]
}

struct DailyMarketRecord: Codable, Identifiable {
    let id: String
    let date: String
    let totalAmount: Double
    let advancers: Int
    let decliners: Int
    let limitUpCount: Int
    let limitDownCount: Int
    let temperature: Int
    let topSectors: [String]
}

struct StockAlertEvent: Codable, Identifiable {
    let id: String
    let timestamp: Date
    let title: String
    let detail: String
    let level: String
}

struct SourceHealthSnapshot: Codable, Identifiable {
    let id: String
    let timestamp: Date
    let sourceId: String
    let name: String
    let state: String
    let detail: String
}

struct MarketHistoryPayload: Codable {
    var intraday: [IntradayMarketSnapshot] = []
    var daily: [DailyMarketRecord] = []
    var alerts: [StockAlertEvent] = []
    var sourceHealth: [SourceHealthSnapshot] = []
}

final class MarketHistoryStore {
    static let shared = MarketHistoryStore()

    private let url: URL
    private let queue = DispatchQueue(label: "StockBar.MarketHistoryStore")

    private init() {
        url = AppStoragePaths.baseDirectory.appendingPathComponent("market-history.json")
        migrateLegacyHistoryIfNeeded()
    }

    func load() -> MarketHistoryPayload {
        queue.sync {
            guard let data = try? Data(contentsOf: url),
                  let payload = try? JSONDecoder.stockBar.decode(MarketHistoryPayload.self, from: data) else {
                return MarketHistoryPayload()
            }
            return payload
        }
    }

    func record(analysis: MarketAnalysis, quotes: [StockQuote], alerts: [StockAlertEvent]) -> MarketHistoryPayload {
        queue.sync {
            var payload = loadUnlocked()
            let now = Date()
            let day = Self.dayString(now)
            let snapshot = IntradayMarketSnapshot(
                id: UUID().uuidString,
                timestamp: now,
                totalAmount: analysis.volume.totalAmount,
                advancers: analysis.breadth.advancers,
                decliners: analysis.breadth.decliners,
                unchanged: analysis.breadth.unchanged,
                limitUpCount: analysis.shortTermEmotion.limitUpCount,
                limitDownCount: analysis.shortTermEmotion.limitDownCount,
                temperature: analysis.temperature,
                topSectors: Array(analysis.sectorStrengthScores.prefix(5).map(\.name)),
                watchlistChanges: Dictionary(uniqueKeysWithValues: quotes.map { ($0.code, $0.changePct) })
            )
            payload.intraday.append(snapshot)
            payload.intraday = payload.intraday
                .filter { Self.dayString($0.timestamp) == day }
                .suffixArray(240)

            let daily = DailyMarketRecord(
                id: day,
                date: day,
                totalAmount: analysis.volume.totalAmount,
                advancers: analysis.breadth.advancers,
                decliners: analysis.breadth.decliners,
                limitUpCount: analysis.shortTermEmotion.limitUpCount,
                limitDownCount: analysis.shortTermEmotion.limitDownCount,
                temperature: analysis.temperature,
                topSectors: Array(analysis.sectorStrengthScores.prefix(5).map(\.name))
            )
            payload.daily.removeAll { $0.date == day }
            payload.daily.append(daily)
            payload.daily = payload.daily.sorted { $0.date < $1.date }.suffixArray(90)

            payload.alerts.append(contentsOf: alerts)
            payload.alerts = payload.alerts.suffixArray(80)
            payload.sourceHealth.append(contentsOf: analysis.sourceStatuses.map { status in
                SourceHealthSnapshot(
                    id: UUID().uuidString,
                    timestamp: now,
                    sourceId: status.id,
                    name: status.name,
                    state: status.state.rawValue,
                    detail: status.detail
                )
            })
            payload.sourceHealth = payload.sourceHealth.suffixArray(600)
            saveUnlocked(payload)
            MarketSQLiteStore.shared.record(payload: payload)
            return payload
        }
    }

    private func loadUnlocked() -> MarketHistoryPayload {
        guard let data = try? Data(contentsOf: url),
              let payload = try? JSONDecoder.stockBar.decode(MarketHistoryPayload.self, from: data) else {
            return MarketHistoryPayload()
        }
        return payload
    }

    private func migrateLegacyHistoryIfNeeded() {
        guard !FileManager.default.fileExists(atPath: url.path) else { return }
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let legacy = appSupport
            .appendingPathComponent("StockBar", isDirectory: true)
            .appendingPathComponent("market-history.json")
        guard legacy.path != url.path, FileManager.default.fileExists(atPath: legacy.path) else { return }
        try? FileManager.default.copyItem(at: legacy, to: url)
    }

    private func saveUnlocked(_ payload: MarketHistoryPayload) {
        guard let data = try? JSONEncoder.stockBar.encode(payload) else { return }
        try? data.write(to: url, options: [.atomic])
    }

    private static func dayString(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "Asia/Shanghai")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}

private extension Array {
    func suffixArray(_ maxCount: Int) -> [Element] {
        Array(suffix(maxCount))
    }
}

private extension JSONEncoder {
    static var stockBar: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

private extension JSONDecoder {
    static var stockBar: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

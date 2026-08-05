import Foundation

struct StockConfig: Codable, Identifiable, Equatable {
    var id: String { code }
    var code: String
    var market: String
    var name: String

    var tencentCode: String {
        let mkt = market == "sh" ? "sh" : "sz"
        return "\(mkt)\(code)"
    }

    var secid: String {
        "\(market == "sh" ? "1" : "0").\(code)"
    }
}

enum DisplayMode: String, Codable, CaseIterable {
    case dot
    case text
}

struct AlertSettings: Codable, Equatable {
    var enabled: Bool = false
    var systemNotifications: Bool = false
    var stockChangePctThreshold: Double = 5
    var stockRelativePctThreshold: Double = 2
    var stockVolumeRatioThreshold: Double = 2
    var marketAmountThreshold: Double = 1_000_000_000_000
    var advancersThreshold: Int = 4000
    var declinersThreshold: Int = 4000
    var limitUpThreshold: Int = 80
    var limitDownThreshold: Int = 20
}

struct DataSourceSettings: Codable, Equatable {
    var tencentQuotes: Bool = true
    var eastMoneyMarket: Bool = true
    var sinaIndustry: Bool = true
    var limitPool: Bool = true
    var historicalKLine: Bool = true
}

struct AppConfig: Codable {
    var stocks: [StockConfig] = [
        StockConfig(code: "510300", market: "sh", name: "沪深300ETF"),
        StockConfig(code: "510500", market: "sh", name: "中证500ETF"),
        StockConfig(code: "159915", market: "sz", name: "创业板ETF"),
    ]
    var pollInterval: Int = 2
    var displayMode: DisplayMode = .dot
    var bossKeyEnabled: Bool = true
    var alerts: AlertSettings = AlertSettings()
    var dataSources: DataSourceSettings = DataSourceSettings()
    var positions: [PortfolioPosition] = []

    enum CodingKeys: String, CodingKey {
        case stocks
        case pollInterval
        case displayMode
        case bossKeyEnabled
        case alerts
        case dataSources
        case positions
    }

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        stocks = try container.decodeIfPresent([StockConfig].self, forKey: .stocks) ?? Self().stocks
        pollInterval = try container.decodeIfPresent(Int.self, forKey: .pollInterval) ?? 2
        displayMode = try container.decodeIfPresent(DisplayMode.self, forKey: .displayMode) ?? .dot
        bossKeyEnabled = try container.decodeIfPresent(Bool.self, forKey: .bossKeyEnabled) ?? true
        alerts = try container.decodeIfPresent(AlertSettings.self, forKey: .alerts) ?? AlertSettings()
        dataSources = try container.decodeIfPresent(DataSourceSettings.self, forKey: .dataSources) ?? DataSourceSettings()
        positions = try container.decodeIfPresent([PortfolioPosition].self, forKey: .positions) ?? []
    }
}

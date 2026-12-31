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
    /// AllTick 作为 EastMoney 的冷备/跨源校验源（免费版日限 1000 次）。
    var alltickFallback: Bool = false
    /// AllTick 免费 Token，在 https://alltick.co/register 注册后获取。
    var alltickToken: String = ""
    /// 国家队 ETF / 个股信号：按季报十大持有人关键词匹配，估算加减仓。
    var nationalTeamSignals: Bool = true
    /// 国家队信号刷新频率（小时）。季报数据低频，默认 24 小时一次。
    var nationalTeamRefreshHours: Int = 24
}

enum LLMBackend: String, Codable, CaseIterable {
    case disabled = "disabled"
    case trae = "trae"
    case kimi = "kimi"

    var displayName: String {
        switch self {
        case .disabled: return "关闭"
        case .trae: return "Trae CLI"
        case .kimi: return "Kimi CLI"
        }
    }
}

struct LLMSettings: Codable, Equatable {
    /// AI 能力后端：关闭 / Trae CLI / Kimi CLI，走本机环境可执行文件。
    var backend: LLMBackend = .disabled
    /// Trae CLI 可执行路径，留空走 PATH 中的 `trae`。
    var traeBinaryPath: String = "trae"
    /// Kimi CLI 可执行路径，留空走 PATH 中的 `kimi`。
    var kimiBinaryPath: String = "kimi"
    /// 可选的自定义模型名，留空使用各 CLI 默认模型。
    var modelOverride: String = ""
    /// 单请求最大 token（软提示，实际以 CLI 支持为准）。
    var maxTokens: Int = 1024
    /// 温度。
    var temperature: Double = 0.3
    /// 是否在 AI 理解 / 点评等面板启用。
    var enableSmartScreenReasoning: Bool = true
    var enableMarketCommentary: Bool = true
    var enableTungstenCommentary: Bool = true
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
    var llm: LLMSettings = LLMSettings()
    var positions: [PortfolioPosition] = []
    /// 排序策略：自定义 + 内建策略副本。默认选中的那个由 isDefault 或 selectedStrategyID 决定。
    var rankingStrategies: [RankingStrategy] = RankingStrategy.builtins
    /// 当前筛选默认使用的排序策略 ID
    var selectedStrategyID: String = RankingStrategy.defaultRanking.id

    enum CodingKeys: String, CodingKey {
        case stocks
        case pollInterval
        case displayMode
        case bossKeyEnabled
        case alerts
        case dataSources
        case llm
        case positions
        case rankingStrategies
        case selectedStrategyID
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
        llm = try container.decodeIfPresent(LLMSettings.self, forKey: .llm) ?? LLMSettings()
        positions = try container.decodeIfPresent([PortfolioPosition].self, forKey: .positions) ?? []
        rankingStrategies = try container.decodeIfPresent([RankingStrategy].self, forKey: .rankingStrategies) ?? RankingStrategy.builtins
        selectedStrategyID = try container.decodeIfPresent(String.self, forKey: .selectedStrategyID) ?? RankingStrategy.defaultRanking.id
        if rankingStrategies.isEmpty {
            rankingStrategies = RankingStrategy.builtins
        }
        if !rankingStrategies.contains(where: { $0.id == selectedStrategyID }) {
            selectedStrategyID = rankingStrategies.first?.id ?? RankingStrategy.defaultRanking.id
        }
    }
}

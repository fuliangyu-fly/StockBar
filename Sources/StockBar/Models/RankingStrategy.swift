import Foundation

/// 归一化方向：值越大越好 vs 越小越好
enum DimensionDirection: String, Codable, CaseIterable, Hashable {
    case higher = "值越大排越前"
    case lower = "值越小排越前"
}

/// 可参与排序的维度键。注意：并非每个维度都有实时行情，缺数据时按缺失值处理。
enum RankingDimensionKey: String, Codable, CaseIterable, Hashable, Identifiable {
    /// 题材/概念热度得分 0~100
    case conceptScore = "概念分"
    /// 当日涨跌幅 %
    case changePct = "涨跌幅"
    /// 换手率 %
    case turnoverRate = "换手率"
    /// 连板高度（板数）
    case consecutiveBoards = "连板高度"
    /// N 日内涨停次数
    case limitUpCount = "涨停次数"
    /// 板块资金强度（主力净流入等综合）0~100
    case sectorFund = "板块资金强度"
    /// 个股题材强度（概念关联度）0~100
    case topicStrength = "题材强度"
    /// 5 日主力净流入（元）
    case mainNetInflow5d = "5日主力净流入"
    /// 近期涨停记忆（近 20 日曾涨停的天数/强度 0~100）
    case limitUpMemory = "近期涨停记忆"
    /// 成交额（元）
    case amount = "成交额"
    /// 量比
    case volumeRatio = "量比"
    /// 振幅 %
    case amplitude = "振幅"

    var id: String { rawValue }

    var displayName: String { rawValue }

    /// 默认的方向和单位展示
    var defaultDirection: DimensionDirection {
        switch self {
        case .conceptScore, .changePct, .turnoverRate, .consecutiveBoards,
             .limitUpCount, .sectorFund, .topicStrength, .mainNetInflow5d,
             .limitUpMemory, .amount, .volumeRatio, .amplitude:
            return .higher
        }
    }

    var unitLabel: String {
        switch self {
        case .changePct, .turnoverRate, .amplitude: return "%"
        case .consecutiveBoards, .limitUpCount: return "板"
        case .amount, .mainNetInflow5d: return "元"
        case .volumeRatio: return "x"
        default: return "分"
        }
    }
}

/// 单个排序维度：维度键 + 权重百分比 + 方向
struct RankingDimension: Codable, Equatable, Hashable, Identifiable {
    var id: String { key.rawValue }
    var key: RankingDimensionKey
    var weight: Double // 0~1 之间的权重
    var direction: DimensionDirection

    init(key: RankingDimensionKey, weight: Double, direction: DimensionDirection? = nil) {
        self.key = key
        self.weight = max(0, min(1, weight))
        self.direction = direction ?? key.defaultDirection
    }
}

/// 一个完整的排序策略
struct RankingStrategy: Codable, Equatable, Hashable, Identifiable {
    var id: String
    var name: String
    var remark: String
    var isDefault: Bool
    var dimensions: [RankingDimension]

    init(
        id: String = UUID().uuidString,
        name: String,
        remark: String = "",
        isDefault: Bool = false,
        dimensions: [RankingDimension]
    ) {
        self.id = id
        self.name = name
        self.remark = remark
        self.isDefault = isDefault
        self.dimensions = dimensions
    }

    /// 归一化权重和为 1（按百分比展示时使用总和换算）
    mutating func normalizeWeights() {
        let total = dimensions.reduce(0) { $0 + $1.weight }
        guard total > 0 else { return }
        dimensions = dimensions.map { dim in
            var d = dim
            d.weight = dim.weight / total
            return d
        }
    }

    var normalized: RankingStrategy {
        var copy = self
        copy.normalizeWeights()
        return copy
    }

    /// 展示用的权重百分比字典
    var weightPercents: [RankingDimensionKey: Int] {
        let total = dimensions.reduce(0) { $0 + $1.weight }
        guard total > 0 else { return [:] }
        var result: [RankingDimensionKey: Int] = [:]
        for d in dimensions {
            result[d.key] = Int(round(d.weight / total * 100))
        }
        return result
    }
}

// MARK: - 预设策略

extension RankingStrategy {
    /// 默认排序：概念热度 + 涨跌幅 + 换手率
    static let defaultRanking = RankingStrategy(
        id: "builtin-default",
        name: "默认排序",
        remark: "概念热度 + 涨跌幅 + 换手率的综合排序",
        isDefault: true,
        dimensions: [
            RankingDimension(key: .conceptScore, weight: 0.4),
            RankingDimension(key: .changePct, weight: 0.3),
            RankingDimension(key: .turnoverRate, weight: 0.3)
        ]
    )

    /// 短线基因排序：连板高度 + 涨停次数 + 概念分
    static let shortTermGene = RankingStrategy(
        id: "builtin-short-gene",
        name: "短线基因排序",
        remark: "情绪基因",
        dimensions: [
            RankingDimension(key: .consecutiveBoards, weight: 1/3),
            RankingDimension(key: .limitUpCount, weight: 1/3),
            RankingDimension(key: .conceptScore, weight: 1/3)
        ]
    )

    /// 二波启动综合排序
    static let secondWaveLaunch = RankingStrategy(
        id: "builtin-second-wave",
        name: "二波启动综合排序",
        remark: "二波候选筛出后，仅按题材热度、板块资金、个股主力资金和涨停记忆排序；筹码与形态只作为筛选条件，不参与排序。",
        dimensions: [
            RankingDimension(key: .topicStrength, weight: 0.31),
            RankingDimension(key: .sectorFund, weight: 0.23),
            RankingDimension(key: .mainNetInflow5d, weight: 0.15),
            RankingDimension(key: .limitUpMemory, weight: 0.15),
            RankingDimension(key: .conceptScore, weight: 0.16)
        ]
    )

    static let builtins: [RankingStrategy] = [
        .secondWaveLaunch,
        .shortTermGene,
        .defaultRanking
    ]
}

// MARK: - 待排序对象 + 评分引擎

/// 参与综合评分的股票特征快照。数据项可为 nil，缺失时在该维度上赋中位。
struct RankableStock: Identifiable {
    let id: String
    let code: String
    let name: String
    let industry: String

    /// 现价
    let price: Double?
    let changePct: Double?
    let amount: Double?
    let turnoverRate: Double?
    let volumeRatio: Double?
    let amplitude: Double?

    /// 概念标签数
    let conceptCount: Int
    /// 题材/概念综合热度分 0~100
    let conceptScore: Double
    /// 题材强度 0~100（板块关联 + 热点重合度）
    let topicStrength: Double
    /// 板块资金强度 0~100
    let sectorFundStrength: Double
    /// 近 5 日主力净流入（元），可为负
    let mainNetInflow5d: Double?
    /// 连板高度
    let consecutiveBoards: Int
    /// 近 N 日涨停次数
    let limitUpCount: Int
    /// 近期涨停记忆 0~100
    let limitUpMemory: Double
    /// 概念标签
    let concepts: [String]

    init(
        id: String = UUID().uuidString,
        code: String,
        name: String,
        industry: String = "",
        price: Double? = nil,
        changePct: Double? = nil,
        amount: Double? = nil,
        turnoverRate: Double? = nil,
        volumeRatio: Double? = nil,
        amplitude: Double? = nil,
        conceptCount: Int = 0,
        conceptScore: Double = 50,
        topicStrength: Double = 50,
        sectorFundStrength: Double = 50,
        mainNetInflow5d: Double? = nil,
        consecutiveBoards: Int = 0,
        limitUpCount: Int = 0,
        limitUpMemory: Double = 30,
        concepts: [String] = []
    ) {
        self.id = id
        self.code = code
        self.name = name
        self.industry = industry
        self.price = price
        self.changePct = changePct
        self.amount = amount
        self.turnoverRate = turnoverRate
        self.volumeRatio = volumeRatio
        self.amplitude = amplitude
        self.conceptCount = conceptCount
        self.conceptScore = conceptScore
        self.topicStrength = topicStrength
        self.sectorFundStrength = sectorFundStrength
        self.mainNetInflow5d = mainNetInflow5d
        self.consecutiveBoards = consecutiveBoards
        self.limitUpCount = limitUpCount
        self.limitUpMemory = limitUpMemory
        self.concepts = concepts
    }

    /// 按 key 读取原始值（缺失返回 nil）
    func rawValue(for key: RankingDimensionKey) -> Double? {
        switch key {
        case .conceptScore: return conceptScore
        case .changePct: return changePct
        case .turnoverRate: return turnoverRate
        case .consecutiveBoards: return Double(consecutiveBoards)
        case .limitUpCount: return Double(limitUpCount)
        case .sectorFund: return sectorFundStrength
        case .topicStrength: return topicStrength
        case .mainNetInflow5d: return mainNetInflow5d
        case .limitUpMemory: return limitUpMemory
        case .amount: return amount
        case .volumeRatio: return volumeRatio
        case .amplitude: return amplitude
        }
    }
}

/// 评分结果：单个股票的综合分 + 每维度分
struct RankedStock: Identifiable {
    let stock: RankableStock
    let totalScore: Double
    let dimensionScores: [RankingDimensionKey: Double] // 已加权后的分
    let dimensionRaw: [RankingDimensionKey: Double?]

    var id: String { stock.id }
}

enum RankingEngine {
    /// Min-Max 归一化加权求和：每个维度数据先缩放到 0~1（方向决定极值），缺失值用该维度中位数代替，再按权重求和并映射到 0~10 区间。
    static func score(strategy: RankingStrategy, candidates: [RankableStock]) -> [RankedStock] {
        let normalizedStrategy = strategy.normalized
        var dimensionValues: [RankingDimensionKey: [Double]] = [:]
        for dim in normalizedStrategy.dimensions {
            dimensionValues[dim.key] = candidates.compactMap { $0.rawValue(for: dim.key) }
        }

        func stats(_ values: [Double]) -> (min: Double, max: Double, median: Double) {
            guard !values.isEmpty else { return (0, 1, 0.5) }
            let sorted = values.sorted()
            let mn = sorted.first!
            let mx = sorted.last!
            let med: Double
            if sorted.count.isMultiple(of: 2) {
                med = (sorted[sorted.count / 2 - 1] + sorted[sorted.count / 2]) / 2
            } else {
                med = sorted[sorted.count / 2]
            }
            return (mn, mx == mn ? mn + 1 : mx, med)
        }

        var ranges: [RankingDimensionKey: (min: Double, max: Double, median: Double)] = [:]
        for (key, values) in dimensionValues {
            ranges[key] = stats(values)
        }

        return candidates.map { stock in
            var weightedSum = 0.0
            var perDimScore: [RankingDimensionKey: Double] = [:]
            var perDimRaw: [RankingDimensionKey: Double?] = [:]
            for dim in normalizedStrategy.dimensions {
                let r = ranges[dim.key]!
                let raw = stock.rawValue(for: dim.key) ?? r.median
                perDimRaw[dim.key] = raw
                var normalized: Double
                if r.max == r.min {
                    normalized = 0.5
                } else {
                    normalized = (raw - r.min) / (r.max - r.min)
                    normalized = max(0, min(1, normalized))
                }
                if dim.direction == .lower {
                    normalized = 1 - normalized
                }
                let weighted = normalized * dim.weight
                perDimScore[dim.key] = weighted
                weightedSum += weighted
            }
            // 映射到 0~10 的综合评分
            let total = weightedSum * 10
            return RankedStock(stock: stock, totalScore: total, dimensionScores: perDimScore, dimensionRaw: perDimRaw)
        }
        .sorted { $0.totalScore > $1.totalScore }
    }
}

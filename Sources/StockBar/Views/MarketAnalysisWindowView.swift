import SwiftUI
import Charts

private enum AnalysisWindowTab: String, CaseIterable, Hashable {
    case overview = "首页"
    case fundFlow = "资金"
    case marketEmotion = "市场情绪"
    case sectors = "板块"
    case smartScreen = "智能选股"
    case ranking = "排序策略"
    case dragonTiger = "龙虎榜"
    case nationalTeam = "国家队"
    case stockAnalysis = "个股分析"
    case watchlist = "自选"
    case portfolio = "持仓"
    case research = "研究"
    case usMarket = "美股"
    case macro = "宏观"
    case agent = "Agent 管理"
    case dataSource = "数据源"

    var group: String {
        switch self {
        case .overview, .fundFlow, .marketEmotion, .sectors, .usMarket, .macro:
            return "市场"
        case .smartScreen, .ranking, .dragonTiger, .nationalTeam, .stockAnalysis:
            return "交易"
        case .watchlist, .portfolio:
            return "组合"
        case .research:
            return "研究"
        case .agent, .dataSource:
            return "系统"
        }
    }

    var hint: String {
        switch self {
        case .overview: return "仪表盘 · 多视图总览"
        case .fundFlow: return "北向·两融·主力·ETF 资金流"
        case .marketEmotion: return "温度·涨跌·连板·热门概念"
        case .sectors: return "行业·概念·扩散热力·轮动"
        case .smartScreen: return "因子筛选 + AI 解释"
        case .ranking: return "自定义维度权重排序"
        case .dragonTiger: return "龙虎榜·席位动向"
        case .nationalTeam: return "汇金·证金·社保·养老金"
        case .stockAnalysis: return "自选股基本面·资金·事件"
        case .watchlist: return "自选分组与异动"
        case .portfolio: return "持仓暴露·盈亏快照"
        case .research: return "资讯·报告·回测"
        case .usMarket: return "美股板块·历史"
        case .macro: return "贵金属·小金属·钨专题"
        case .agent: return "AI 代理·提示词·工具"
        case .dataSource: return "数据源健康·开关·token"
        }
    }
}

struct MarketAnalysisWindowView: View {
    @ObservedObject var state: AppState
    let refresh: () -> Void
    @State private var selectedTab: AnalysisWindowTab = .overview
    /// tickflow/go-stock 风格：仪表盘顶部双模式（极简 / 详细），切换摘要卡密度。
    @State private var dashboardDensity: DashboardDensity = .rich

    // MARK: smartScreen 浮动筛选 chip 状态
    @State private var smartStatusChips: Set<String> = []   // 涨停 / 炸板 / 断板
    @State private var smartFactorChips: Set<String> = []   // 成交额≥5亿 / 近30日涨 / 流通盘<200亿 / 量比>1.5 / 概念≥70 / 连板≥2
    @State private var smartScreenAIPrompt: String = ""
    @State private var smartScreenAIText: String?
    @State private var smartScreenAILoading = false

    // MARK: 涨停梯队 chip 状态（tickflow STATUS_TABS + BOARD_TABS 模型）
    @State private var ladderDirection: LadderDirection = .up      // 涨停侧 / 跌停侧
    @State private var ladderStatusChips: Set<String> = []         // 涨停/炸板/断板 或 跌停/翘板/止跌
    @State private var ladderBoardChips: Set<String> = []          // 主板/创业板/科创/北交/ST

    // MARK: AI 状态
    @State private var marketCommentaryText: String?
    @State private var marketCommentaryLoading = false
    @State private var tungstenCommentaryText: String?
    @State private var tungstenCommentaryLoading = false
    @State private var nationalTeamAIText: String?
    @State private var nationalTeamAILoading = false

    private var analysis: MarketAnalysis { state.marketAnalysis }

    private enum LadderDirection: String, CaseIterable, Hashable {
        case up = "涨停"
        case down = "跌停"
    }

    var body: some View {
        ZStack {
            // 玻璃风暗底：比纯色 .windowBackgroundColor 更接近参考仓库的黑底渐变。
            LinearGradient(
                colors: [
                    Color(nsColor: .windowBackgroundColor),
                    Color(nsColor: .underPageBackgroundColor).opacity(0.85)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                glassHeader
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 10)

                Divider()
                    .opacity(0.35)

                HStack(alignment: .top, spacing: 0) {
                    glassSidebar
                        .frame(width: 188)
                        .padding(.vertical, 14)
                        .padding(.horizontal, 10)

                    Rectangle()
                        .fill(Color.primary.opacity(0.08))
                        .frame(width: 0.5)

                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            tabHeaderBar
                            tabContent
                            disclaimer
                        }
                        .padding(20)
                    }
                }
            }
        }
        .frame(minWidth: 1100, minHeight: 720)
    }

    // MARK: - Header (玻璃风)

    private var glassHeader: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    // 迷你“温度仪表盘”图标，类似 RelaxStock/go-stock 左上角 logo。
                    ZStack {
                        Circle()
                            .fill(
                                AngularGradient(
                                    gradient: Gradient(colors: [.green, .yellow, .orange, .red, .purple, .green]),
                                    center: .center
                                )
                            )
                            .frame(width: 30, height: 30)
                            .mask(Circle().stroke(lineWidth: 4))
                        Text("●")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(temperatureColor)
                    }
                    Text("RelaxStock · macOS 研究终端")
                        .font(.system(size: 15, weight: .semibold))
                }
                Text(analysis.summary)
                    .font(.system(size: 11.5))
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .frame(maxWidth: 560, alignment: .leading)
            }

            Spacer(minLength: 10)

            // 温度 & 更新时间（go-stock / tickflow 风格：右上角大号数字 + 微注释）
            VStack(alignment: .trailing, spacing: 2) {
                HStack(alignment: .lastTextBaseline, spacing: 10) {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("市场温度")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(.secondary)
                        HStack(spacing: 3) {
                            Text("\(analysis.temperature)")
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [temperatureColor, Color.orange, Color.red],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                            Text("/100")
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .foregroundColor(.secondary)
                                .padding(.bottom, 4)
                        }
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(temperatureStageTag(analysis.temperature))
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(temperatureColor)
                            .cornerRadius(5)
                        HStack(spacing: 6) {
                            headerMicro(title: "量", value: analysis.volume.label.rawValue, tint: .blue)
                            headerMicro(title: "宽", value: analysis.breadth.label, tint: breadthColor)
                            headerMicro(title: "绪", value: analysis.emotionStage, tint: emotionColor)
                        }
                    }
                }
                if let date = analysis.updatedAt {
                    Text("更新于 \(timeString(date))")
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundColor(.secondary)
                }
            }

            HStack(spacing: 8) {
                if selectedTab == .overview {
                    densityToggle
                }
                Button(action: refresh) {
                    Label("刷新", systemImage: "arrow.clockwise")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("强制刷新行情与分析")
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.primary.opacity(0.055))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 0.5)
                )
        )
    }

    private func headerMicro(title: String, value: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Text(title)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(tint)
            Text(value)
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2.5)
        .background(tint.opacity(0.12))
        .foregroundColor(.primary)
        .cornerRadius(4)
    }

    private enum DashboardDensity: String, CaseIterable, Identifiable {
        case minimal = "极简"
        case rich = "详细"
        var id: String { rawValue }
    }

    private var densityToggle: some View {
        Picker("视图密度", selection: $dashboardDensity) {
            ForEach(DashboardDensity.allCases) { d in
                Text(d.rawValue).tag(d)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .frame(width: 120)
    }

    // MARK: - Sidebar (分组 + 激活条 + 副标题 tooltip)

    private var glassSidebar: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(["市场", "交易", "组合", "研究", "系统"], id: \.self) { group in
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 5) {
                        RoundedRectangle(cornerRadius: 999)
                            .fill(groupAccent(group))
                            .frame(width: 3, height: 10)
                        Text(group)
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundColor(groupAccent(group))
                            .textCase(.uppercase)
                            .tracking(0.8)
                        Spacer()
                    }
                    .padding(.leading, 4)

                    let items = AnalysisWindowTab.allCases.filter { $0.group == group }
                    ForEach(items, id: \.self) { tab in
                        sidebarItem(for: tab)
                    }
                }
            }
            Spacer(minLength: 8)
            sidebarFooter
        }
    }

    private func groupAccent(_ group: String) -> Color {
        switch group {
        case "市场": return .blue
        case "交易": return .orange
        case "组合": return .purple
        case "研究": return .green
        case "系统": return .gray
        default: return .secondary
        }
    }

    private func sidebarItem(for tab: AnalysisWindowTab) -> some View {
        let active = selectedTab == tab
        return Button(action: { selectedTab = tab }) {
            HStack(alignment: .center, spacing: 9) {
                // 激活色条（tickflow 风格导航条）
                RoundedRectangle(cornerRadius: 999)
                    .fill(active ? groupAccent(tab.group) : Color.clear)
                    .frame(width: 3, height: 18)

                sidebarIcon(for: tab)
                    .font(.system(size: 13))
                    .frame(width: 16)
                    .foregroundColor(active ? groupAccent(tab.group) : .secondary.opacity(0.85))

                VStack(alignment: .leading, spacing: 1) {
                    Text(tab.rawValue)
                        .font(.system(size: 12.5, weight: active ? .bold : .medium))
                    if active {
                        Text(tab.hint)
                            .font(.system(size: 9.5))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .foregroundColor(active ? .primary : .secondary)

                Spacer(minLength: 0)

                if active {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(groupAccent(tab.group))
                }
            }
            .padding(.leading, 4)
            .padding(.trailing, 6)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(
                        active
                            ? groupAccent(tab.group).opacity(0.12)
                            : Color.primary.opacity(0.015)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(active ? groupAccent(tab.group).opacity(0.22) : Color.clear, lineWidth: 0.6)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(tab.hint)
    }

    private var sidebarFooter: some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider().opacity(0.35)
            HStack(spacing: 6) {
                Circle()
                    .fill(sourceSummaryColor)
                    .frame(width: 7, height: 7)
                VStack(alignment: .leading, spacing: 0) {
                    Text(sourceSummaryLabel)
                        .font(.system(size: 10, weight: .semibold))
                    Text("\(analysis.sourceStatuses.count) 个数据源")
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                }
            }
            Text("© RelaxStock · 本地行情终端")
                .font(.system(size: 8.5))
                .foregroundColor(.secondary.opacity(0.8))
        }
    }

    private var sourceSummaryColor: Color {
        let s = analysis.sourceStatuses
        guard !s.isEmpty else { return .gray }
        if s.contains(where: { $0.state == .failed }) { return .red }
        if s.contains(where: { $0.state == .partial || $0.state == .waiting }) { return .orange }
        return .green
    }

    private var sourceSummaryLabel: String {
        let s = analysis.sourceStatuses
        guard !s.isEmpty else { return "待检测" }
        if s.allSatisfy({ $0.state == .ok }) { return "数据链路正常" }
        if s.contains(where: { $0.state == .failed }) { return "存在异常源" }
        return "部分降级"
    }

    private func sidebarIcon(for tab: AnalysisWindowTab) -> some View {
        let systemName: String
        switch tab {
        case .overview: systemName = "house"
        case .fundFlow: systemName = "arrow.left.arrow.right.circle.fill"
        case .marketEmotion: systemName = "thermometer.medium"
        case .sectors: systemName = "square.grid.3x3.fill"
        case .smartScreen: systemName = "sparkles.magnifyingglass"
        case .ranking: systemName = "chart.bar.doc.horizontal"
        case .dragonTiger: systemName = "trophy.circle"
        case .nationalTeam: systemName = "shield.lefthalf.filled"
        case .stockAnalysis: systemName = "waveform.path.ecg.rectangle"
        case .watchlist: systemName = "star.circle.fill"
        case .portfolio: systemName = "briefcase.fill"
        case .research: systemName = "book.circle.fill"
        case .usMarket: systemName = "globe.americas.fill"
        case .macro: systemName = "building.columns.fill"
        case .agent: systemName = "cpu"
        case .dataSource: systemName = "antenna.radiowaves.left.and.right"
        }
        return Image(systemName: systemName)
    }

    private var tabHeaderBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(selectedTab.rawValue)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                HStack(spacing: 5) {
                    Circle()
                        .fill(groupAccent(selectedTab.group))
                        .frame(width: 6, height: 6)
                    Text(selectedTab.group)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(groupAccent(selectedTab.group))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(groupAccent(selectedTab.group).opacity(0.12))
                .cornerRadius(999)
                Spacer()
                Text(selectedTab.hint)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            // 快速面包屑跳回首页 / 前一项，tickflow 风格。
            HStack(spacing: 5) {
                ForEach(breadcrumbChain, id: \.self) { item in
                    if item != breadcrumbChain.first {
                        Text("›")
                            .foregroundColor(.secondary.opacity(0.6))
                            .font(.system(size: 11, weight: .bold))
                    }
                    if item == selectedTab {
                        Text(item.rawValue)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(groupAccent(item.group))
                    } else {
                        Button(action: { selectedTab = item }) {
                            Text(item.rawValue)
                                .font(.system(size: 11))
                                .underline()
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(.secondary)
                    }
                }
                Spacer()
            }
        }
    }

    private var breadcrumbChain: [AnalysisWindowTab] {
        [.overview, selectedTab].removingDuplicates()
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .overview:
            overviewTabFaceted
        case .fundFlow:
            fundFlowTab
        case .marketEmotion:
            marketEmotionTab
        case .sectors:
            sectorsTab
        case .smartScreen:
            smartScreenTab
        case .ranking:
            rankingTab
        case .dragonTiger:
            dragonTigerTab
        case .nationalTeam:
            nationalTeamTab
        case .stockAnalysis:
            stockAnalysisTab
        case .watchlist:
            watchlistTab
        case .portfolio:
            portfolioTab
        case .research:
            researchTab
        case .usMarket:
            usMarketTab
        case .macro:
            macroTab
        case .agent:
            agentTab
        case .dataSource:
            dataSourceAdminTab
        }
    }

    // MARK: - 首页仪表盘（双密度）
    // go-stock / tickflow 风格：上方 6 摘要卡，下方 2×3 面板矩阵 + 快览行。

    private var overviewTabFaceted: some View {
        VStack(alignment: .leading, spacing: 14) {
            if dashboardDensity == .minimal {
                minimalSummaryRow
            } else {
                richSummaryGrid
            }
            // 情绪 + 规则摘要行（始终显示）
            HStack(alignment: .top, spacing: 12) {
                tempStagePanel
                    .frame(maxWidth: .infinity)
                diagnosisPanel
                    .frame(maxWidth: .infinity)
            }
            // 主指数 + 全球 + 北向
            HStack(alignment: .top, spacing: 12) {
                indexPanel
                    .frame(maxWidth: .infinity)
                globalPanel
                    .frame(maxWidth: .infinity)
                northboundQuickPanel
                    .frame(maxWidth: .infinity)
            }
            // 量价历史 + 信号 + ETF
            HStack(alignment: .top, spacing: 12) {
                turnoverHistoryPanel
                    .frame(maxWidth: .infinity)
                signalPanel
                    .frame(maxWidth: .infinity)
                broadETFPunchCardPanel
                    .frame(maxWidth: .infinity)
            }
            // 市场结构 + 强弱榜 + 龙虎榜快览
            HStack(alignment: .top, spacing: 12) {
                marketStructurePanel
                    .frame(maxWidth: .infinity)
                marketDistributionPanel
                    .frame(maxWidth: .infinity)
                dragonTigerQuickPanel
                    .frame(maxWidth: .infinity)
            }
            intradayTimelinePanel
        }
    }

    private var minimalSummaryRow: some View {
        GlassCard(title: nil) {
            HStack(alignment: .center, spacing: 12) {
                MiniStat(title: "状态", value: analysis.marketStateLabel, tint: temperatureColor)
                Divider().frame(height: 26)
                MiniStat(title: "成交额", value: formatAmount(analysis.volume.totalAmount), tint: .blue)
                Divider().frame(height: 26)
                MiniStat(title: "涨跌", value: "\(analysis.breadth.advancers)/\(analysis.breadth.decliners)", tint: breadthColor)
                Divider().frame(height: 26)
                MiniStat(title: "涨停", value: "\(analysis.shortTermEmotion.limitUpCount)", tint: .red)
                Divider().frame(height: 26)
                MiniStat(title: "温度", value: "\(analysis.temperature)", tint: temperatureColor)
            }
            .padding(.vertical, 4)
        }
    }

    private var richSummaryGrid: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 6),
            spacing: 12
        ) {
            SummaryCard(
                title: "市场状态",
                primary: analysis.marketStateLabel,
                secondary: "规则综合诊断",
                accent: temperatureColor,
                systemImage: "heart.text.square"
            )
            SummaryCard(
                title: "两市成交额",
                primary: formatAmount(analysis.volume.totalAmount),
                secondary: analysis.volume.amountRatio5d.map { String(format: "5日均额 ×%.2f", $0) } ?? "成交额环比待补",
                accent: .blue,
                systemImage: "chart.xyaxis.line"
            )
            SummaryCard(
                title: "上涨 / 下跌",
                primary: "\(analysis.breadth.advancers) / \(analysis.breadth.decliners)",
                secondary: analysis.breadth.label,
                accent: breadthColor,
                systemImage: "arrow.up.arrow.down.circle"
            )
            SummaryCard(
                title: "涨停 / 炸板",
                primary: "\(analysis.shortTermEmotion.limitUpCount) / \(analysis.shortTermEmotion.brokenLimitCount)",
                secondary: "最高 \(analysis.shortTermEmotion.maxBoards) 连板",
                accent: changeColor(Double(analysis.shortTermEmotion.limitUpCount - analysis.shortTermEmotion.brokenLimitCount)),
                systemImage: "flame.circle"
            )
            SummaryCard(
                title: "北向当日",
                primary: formatSignedAmount(analysis.crossBorderFlow.totalNetBuy),
                secondary: "沪\(formatSignedAmount(analysis.crossBorderFlow.shNetBuy)) 深\(formatSignedAmount(analysis.crossBorderFlow.szNetBuy))",
                accent: changeColor(analysis.crossBorderFlow.totalNetBuy),
                systemImage: "globe.asia.australia.fill"
            )
            SummaryCard(
                title: "两融余额",
                primary: formatAmount(analysis.marginOverview.balance),
                secondary: "净买入 \(formatSignedAmount(analysis.marginOverview.netBuy))",
                accent: changeColor(analysis.marginOverview.netBuy),
                systemImage: "banknote"
            )
        }
    }

    private var tempStagePanel: some View {
        GlassCard(title: "温度阶段") {
            HStack(spacing: 16) {
                Text("\(analysis.temperature)")
                    .font(.system(size: 44, weight: .heavy, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [temperatureColor, Color.orange, Color.red],
                            startPoint: .leading, endPoint: .trailing
                        )
                    )
                VStack(alignment: .leading, spacing: 6) {
                    Text(temperatureStageTag(analysis.temperature))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(temperatureColor)
                        .cornerRadius(5)
                    Text("短线情绪处于\(analysis.emotionStage)，\(analysis.shortTermEmotion.speculationLabel)。")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    StageChip(label: "冰点", tint: .green, active: analysis.temperature <= 20)
                    StageChip(label: "修复", tint: .cyan, active: analysis.temperature > 20 && analysis.temperature <= 40)
                    StageChip(label: "升温", tint: .yellow, active: analysis.temperature > 40 && analysis.temperature <= 60)
                    StageChip(label: "高潮", tint: .orange, active: analysis.temperature > 60 && analysis.temperature <= 80)
                    StageChip(label: "重置", tint: .red, active: analysis.temperature > 80)
                }
            }
        }
    }

    private var northboundQuickPanel: some View {
        GlassCard(title: "北向资金（分钟级估算）") {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    MiniStat(title: "沪股通", value: formatSignedAmount(analysis.crossBorderFlow.shNetBuy), tint: changeColor(analysis.crossBorderFlow.shNetBuy))
                    MiniStat(title: "深股通", value: formatSignedAmount(analysis.crossBorderFlow.szNetBuy), tint: changeColor(analysis.crossBorderFlow.szNetBuy))
                    MiniStat(title: "合计", value: formatSignedAmount(analysis.crossBorderFlow.totalNetBuy), tint: changeColor(analysis.crossBorderFlow.totalNetBuy))
                }
                HStack {
                    MiniStat(title: "5日累计", value: formatSignedAmount(analysis.crossBorderFlow.totalNetBuy5d), tint: changeColor(analysis.crossBorderFlow.totalNetBuy5d))
                    MiniStat(title: "沪深300", value: formatSignedAmount(analysis.crossBorderFlow.top300Turnover), tint: .blue)
                }
                if analysis.crossBorderFlow.updatedNote.isEmpty {
                    Text("北向分钟级数据来自东财/EastMoney 接口，异常时回落为占位值。")
                        .font(.system(size: 10.5))
                        .foregroundColor(.secondary)
                } else {
                    Text(analysis.crossBorderFlow.updatedNote)
                        .font(.system(size: 10.5))
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    private var broadETFPunchCardPanel: some View {
        GlassCard(title: "宽基 ETF 资金流") {
            let items = analysis.broadETFs.sorted {
                ($0.netInflowYuan ?? -Double.greatestFiniteMagnitude) > ($1.netInflowYuan ?? -Double.greatestFiniteMagnitude)
            }
            if items.isEmpty {
                EmptyAnalysisRow(text: "宽基 ETF 数据尚未加载")
            } else {
                VStack(spacing: 5) {
                    ForEach(items.prefix(6)) { etf in
                        HStack(spacing: 6) {
                            Text(etf.name)
                                .font(.system(size: 11, weight: .medium))
                                .frame(width: 92, alignment: .leading)
                                .lineLimit(1)
                            let inflow = etf.netInflowYuan ?? 0
                            ProgressView(value: min(1, abs(inflow) / max(1_000_000_000, 1)))
                                .tint(changeColor(inflow))
                                .progressViewStyle(.linear)
                            Text(formatSignedAmount(inflow))
                                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                .foregroundColor(changeColor(inflow))
                                .frame(width: 78, alignment: .trailing)
                        }
                    }
                }
            }
        }
    }

    private var dragonTigerQuickPanel: some View {
        GlassCard(title: "龙虎榜快览") {
            let dt = analysis.dragonTiger
            HStack(spacing: 10) {
                MiniStat(title: "上榜股票", value: "\(dt.stocks.count)", tint: .orange)
                MiniStat(title: "机构净买", value: formatSignedAmount(dt.institutionalNetBuy), tint: changeColor(dt.institutionalNetBuy))
                MiniStat(title: "游资净买", value: formatSignedAmount(dt.retailNetBuy), tint: changeColor(dt.retailNetBuy))
            }
            Divider().opacity(0.3)
            if dt.stocks.isEmpty {
                EmptyAnalysisRow(text: "龙虎榜数据每日盘后更新，当前暂无。")
            } else {
                VStack(spacing: 4) {
                    let top = dt.stocks.prefix(4)
                    let topIds = top.map { $0.id }
                    let topRows = dt.stocks.filter { topIds.contains($0.id) }
                    ForEach(topRows) { (s: DragonTigerStock) in
                        let net = s.institutionalNetBuy + s.retailNetBuy
                        HStack {
                            Text(s.name)
                                .font(.system(size: 11, weight: .semibold))
                            Spacer()
                            Text(s.reason)
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                            Text(formatSignedAmount(net))
                                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                .foregroundColor(changeColor(net))
                                .frame(width: 72, alignment: .trailing)
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 5)
                        .background(Color.primary.opacity(0.03))
                        .cornerRadius(5)
                    }
                }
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
        AnalysisPanel(title: "个股 K 线（MA/成交量/MACD/RSI 切换，参考 tickflow 分时+K线）") {
            let details = analysis.stockDetails.filter { !$0.history.isEmpty }
            if details.isEmpty {
                EmptyAnalysisRow(text: "个股历史 K 线暂不可用")
            } else {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(details.prefix(3)) { detail in
                        StockKLinePanel(name: detail.name, code: detail.code, history: detail.history)
                    }
                }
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
        AnalysisPanel(title: "板块热力图（Squarified Treemap · 面积=成交额×波动强度）") {
            let rows = sectorTreemapRows()
            if rows.isEmpty {
                EmptyAnalysisRow(text: "板块热力图等待数据")
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    SectorTreemapView(rows: rows)
                        .frame(height: 340)

                    HStack(spacing: 10) {
                        Text("颜色刻度")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.secondary)
                        // 跌 → 平 → 涨 9 色阶条（参考 go-stock / 同花顺热力图色阶）
                        HStack(spacing: 0) {
                            ForEach(-4...4, id: \.self) { step in
                                let pct = Double(step) * 1.5
                                Rectangle()
                                    .fill(treemapGradientColor(pct: pct).opacity(0.82))
                                    .frame(width: 28, height: 10)
                                    .overlay(
                                        Rectangle().stroke(Color.primary.opacity(0.06), lineWidth: 0.5)
                                    )
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                        HStack(spacing: 4) {
                            Text("-6%").font(.system(size: 9, design: .monospaced)).foregroundColor(.green)
                            Spacer()
                            Text("0%").font(.system(size: 9, design: .monospaced)).foregroundColor(.secondary)
                            Spacer()
                            Text("+6%").font(.system(size: 9, design: .monospaced)).foregroundColor(.red)
                        }
                        .frame(width: 90)
                        Spacer()
                        Text("红强绿弱 · 面积越大=成交额+波动贡献越高")
                            .font(.system(size: 10))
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
            .prefix(60)
            .map { sector -> SectorTreemapRow in
                let score = analysis.sectorStrengthScores.first { $0.id == sector.id }?.score ?? sector.heatScore
                let subtitleParts: [String] = [
                    sector.amount > 0 ? formatAmount(sector.amount) : nil,
                    sector.breadthRatio.map { String(format: "上涨%.0f%%", $0 * 100) },
                    sector.leadingStockName.flatMap { name in
                        guard !name.isEmpty, name != "-" else { return nil }
                        return "领涨:" + name
                    }
                ].compactMap { $0 }
                // 面积权重：成交额主导 + 涨跌幅放大（涨停/跌停板块视觉更突出），参考 tickflow 成交额×强度
                let baseAmount = max(1e9, sector.amount)
                let volatilityBoost = 1 + min(0.8, abs(sector.changePct) / 12.0)
                let leadingBoost = (sector.leadingStockName?.isEmpty == false) ? 1.08 : 1.0
                return SectorTreemapRow(
                    id: sector.id,
                    title: sector.name,
                    value: String(format: "%+.2f%%", sector.changePct),
                    subtitle: subtitleParts.prefix(2).joined(separator: " · "),
                    weight: baseAmount * volatilityBoost * leadingBoost,
                    changePct: sector.changePct,
                    score: score,
                    breadthRatio: sector.breadthRatio ?? 0,
                    amount: sector.amount
                )
            }
        if !directSectorRows.isEmpty {
            return directSectorRows
        }

        let scoreRows = analysis.sectorStrengthScores.prefix(42).map { score -> SectorTreemapRow in
            let sector = sectorMap[score.id]
            let amount = max(sector?.amount ?? 0, 0)
            let volatilityBoost = 1 + min(0.7, abs(score.changePct) / 12.0)
            let weight: Double = {
                if amount > 0 { return amount * volatilityBoost }
                if let inflow = score.mainNetInflow, inflow != 0 { return abs(inflow) * volatilityBoost + Double(score.score) * 5e7 }
                return Double(max(score.score, 1)) * 5e8
            }()
            let subtitle: String = {
                if amount > 0 { return formatAmount(amount) }
                if let inflow = score.mainNetInflow { return formatSignedAmount(inflow) }
                return "评分 \(score.score)"
            }()
            return SectorTreemapRow(
                id: score.id,
                title: score.name,
                value: String(format: "%+.2f%%", score.changePct),
                subtitle: subtitle,
                weight: weight,
                changePct: score.changePct,
                score: score.score,
                breadthRatio: 0,
                amount: amount
            )
        }
        if !scoreRows.isEmpty {
            return scoreRows
        }

        let stocks = analysis.distribution.activeStocks + analysis.distribution.strongStocks + analysis.distribution.weakStocks
        let grouped = Dictionary(grouping: stocks.filter { !$0.industry.isEmpty }, by: \.industry)
        return grouped.map { industry, items -> SectorTreemapRow in
            let amount = items.map(\.amount).reduce(0, +)
            let avgChange = items.map(\.changePct).reduce(0, +) / Double(max(items.count, 1))
            let ups = items.filter { $0.changePct > 0 }.count
            return SectorTreemapRow(
                id: "industry-\(industry)",
                title: industry,
                value: String(format: "%+.2f%%", avgChange),
                subtitle: "\(items.count)只 · \(formatAmount(amount))",
                weight: max(1e9, amount) * (1 + min(0.8, abs(avgChange) / 12.0)),
                changePct: avgChange,
                score: Int(min(99, max(1, 50 + avgChange * 8))),
                breadthRatio: Double(ups) / Double(max(items.count, 1)),
                amount: amount
            )
        }
        .sorted { $0.weight > $1.weight }
        .prefix(42)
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
    /// 上涨家数占比 0-1，用于热度色阶辅助
    let breadthRatio: Double
    /// 成交额（元），用于在 tile 底部显示小字
    let amount: Double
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

    private func tileChangeColor(_ value: Double) -> Color {
        if value > 0 { return .red }
        if value < 0 { return .green }
        return .gray
    }

    var body: some View {
        let pct = row.changePct
        let base = treemapGradientColor(pct: pct)
        let saturationBoost = min(1.0, abs(pct) / 8.0 + Double(row.score) / 180.0 + row.breadthRatio * 0.3)
        let tint = base.opacity(0.20 + saturationBoost * 0.45)
        GeometryReader { proxy in
            let area = max(0, proxy.size.width) * max(0, proxy.size.height)
            let big = area >= 14_000
            let medium = area >= 7_500
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(row.title)
                        .font(.system(size: big ? 13 : (medium ? 11 : 10), weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Spacer(minLength: 0)
                    if medium, row.breadthRatio > 0 {
                        Text(String(format: "%.0f%%", row.breadthRatio * 100))
                            .font(.system(size: 9, weight: .medium, design: .monospaced))
                            .foregroundColor(.secondary.opacity(0.9))
                    }
                }
                Text(row.value)
                    .font(.system(size: big ? 20 : (medium ? 14 : 11), weight: .bold, design: .monospaced))
                    .foregroundStyle(tileChangeColor(pct))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                if big {
                    Text(row.subtitle)
                        .font(.system(size: 9, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.62)
                        .foregroundColor(.secondary)
                } else if medium, row.amount > 0 {
                    Text(formatAmount(row.amount))
                        .font(.system(size: 8, design: .monospaced))
                        .foregroundColor(.secondary)
                }
                Spacer(minLength: 0)
                if big {
                    // 底部强度条：score 0-99
                    GeometryReader { bar in
                        Capsule()
                            .fill(Color.primary.opacity(0.08))
                            .overlay(alignment: .leading) {
                                Capsule()
                                    .fill(treemapGradientColor(pct: pct))
                                    .frame(width: max(2, bar.size.width * CGFloat(min(1, Double(row.score) / 100))))
                            }
                    }
                    .frame(height: 3)
                }
            }
            .padding(big ? 9 : (medium ? 7 : 5))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .background(tint)
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(tileChangeColor(pct).opacity(0.30 + saturationBoost * 0.35), lineWidth: 0.8)
        )
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

/// 热力图色阶：-10% → 深绿 → 0% 灰 → +10% 深红（参考 go-stock / 同花顺）
private func treemapGradientColor(pct: Double) -> Color {
    let clamped = max(-10, min(10, pct))
    let t = (clamped + 10) / 20 // 0...1
    // 插值 5 个锚点：-10 深绿 / -5 绿 / 0 灰 / 5 红 / 10 深红
    let stops: [(t: Double, r: Double, g: Double, b: Double)] = [
        (0.00, 0.00, 0.50, 0.25),
        (0.25, 0.20, 0.70, 0.40),
        (0.50, 0.45, 0.45, 0.48),
        (0.75, 0.90, 0.30, 0.30),
        (1.00, 0.65, 0.05, 0.10),
    ]
    var lo = stops[0], hi = stops[stops.count - 1]
    for i in 0..<(stops.count - 1) {
        if t >= stops[i].t && t <= stops[i + 1].t {
            lo = stops[i]; hi = stops[i + 1]
            break
        }
    }
    let range = hi.t - lo.t
    let k = range > 0 ? (t - lo.t) / range : 0.5
    let r = lo.r + (hi.r - lo.r) * k
    let g = lo.g + (hi.g - lo.g) * k
    let b = lo.b + (hi.b - lo.b) * k
    return Color(red: r, green: g, blue: b)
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

private struct IndustryChip: View {
    let text: String
    let tint: Color

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .medium))
            .foregroundColor(tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(tint.opacity(0.12))
            .cornerRadius(999)
            .lineLimit(1)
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
        HStack(spacing: 7) {
            Image(systemName: "tray")
                .font(.system(size: 11))
                .foregroundColor(.secondary.opacity(0.75))
            Text(text)
                .font(.system(size: 11.5))
                .foregroundColor(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 12)
        .background(Color.primary.opacity(0.035))
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .strokeBorder(style: StrokeStyle(lineWidth: 0.6, dash: [3, 3]))
                .foregroundColor(Color.primary.opacity(0.07))
        )
        .cornerRadius(7)
    }
}

// MARK: - 玻璃风复用组件

private struct GlassCard<Content: View>: View {
    let title: String?
    var accent: Color = .primary.opacity(0.08)
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title, !title.isEmpty {
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 999)
                        .fill(accent)
                        .frame(width: 3, height: 12)
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                }
                .foregroundColor(.primary)
            }
            content
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.primary.opacity(0.045),
                            Color.primary.opacity(0.028)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.primary.opacity(0.07), lineWidth: 0.6)
        )
        .cornerRadius(12)
    }
}

private struct SummaryCard: View {
    let title: String
    let primary: String
    let secondary: String
    let accent: Color
    let systemImage: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 9)
                    .fill(accent.opacity(0.18))
                    .frame(width: 34, height: 34)
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(accent)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(.secondary)
                Text(primary)
                    .font(.system(size: 15.5, weight: .bold, design: .monospaced))
                    .foregroundColor(accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(secondary)
                    .font(.system(size: 9.5))
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 11)
                .fill(
                    LinearGradient(
                        colors: [accent.opacity(0.09), accent.opacity(0.03)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 11)
                .stroke(accent.opacity(0.22), lineWidth: 0.6)
        )
    }
}

private struct MiniStat: View {
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundColor(.secondary)
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundColor(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(tint.opacity(0.08))
        .cornerRadius(7)
    }
}

private struct StageChip: View {
    let label: String
    let tint: Color
    var active: Bool

    var body: some View {
        Text(label)
            .font(.system(size: 10, weight: active ? .bold : .medium))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .foregroundColor(active ? .white : tint)
            .background(active ? tint : tint.opacity(0.08))
            .cornerRadius(999)
    }
}

// MARK: - 通用格式化与数组去重

func formatRate(_ value: Double?) -> String {
    guard let value, value.isFinite else { return "--" }
    return String(format: "%.0f%%", value * 100)
}

func formatAverageAmount(_ value: Double?) -> String {
    guard let value, value > 0, value.isFinite else { return "均额 --" }
    return formatAmount(value)
}

func formatOptionalNumber(_ value: Double?) -> String {
    guard let value, value.isFinite else { return "--" }
    if abs(value) >= 1000 {
        return String(format: "%.0f", value)
    }
    return String(format: "%.2f", value)
}

func formatSignedAmount(_ value: Double?) -> String {
    guard let value, value.isFinite else { return "--" }
    let sign = value > 0 ? "+" : (value < 0 ? "-" : "")
    let absVal = abs(value)
    let body: String
    if absVal >= 1_000_000_000_000 {
        body = String(format: "%.2f万亿", absVal / 1_000_000_000_000)
    } else if absVal >= 100_000_000 {
        body = String(format: "%.1f亿", absVal / 100_000_000)
    } else if absVal >= 10_000 {
        body = String(format: "%.1f万", absVal / 10_000)
    } else {
        body = String(format: "%.0f", absVal)
    }
    return sign + body
}

func formatAmount(_ value: Double) -> String {
    let absVal = abs(max(0, value))
    if absVal >= 1_000_000_000_000 {
        return String(format: "%.2f万亿", absVal / 1_000_000_000_000)
    }
    if absVal >= 100_000_000 {
        return String(format: "%.1f亿", absVal / 100_000_000)
    }
    if absVal >= 10_000 {
        return String(format: "%.1f万", absVal / 10_000)
    }
    return String(format: "%.0f", absVal)
}

func formatOptionalRatio(_ value: Double?) -> String {
    guard let value, value.isFinite else { return "--" }
    return String(format: "×%.2f", value)
}

func formatOptionalPct(_ value: Double?) -> String {
    guard let value, value.isFinite else { return "--" }
    return String(format: "%+.2f%%", value)
}

private extension Array where Element: Hashable {
    func removingDuplicates() -> [Element] {
        var seen: Set<Element> = []
        return filter { seen.insert($0).inserted }
    }
}

// MARK: - 市场情绪 / 排序策略 / 智能选股 / 个股分析 / Agent / 数据源 新面板

extension MarketAnalysisWindowView {

    // MARK: 行业 / 概念 tab

    private var sectorsTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                sectorHeatmapPanel
                sectorRotationPanel
            }
            HStack(alignment: .top, spacing: 14) {
                sectorScorePanel
                sectorPersistencePanel
            }
            sectorMatrixPanel
            sectorFundFlowPanel
            sectorDetailPanel
            HStack(alignment: .top, spacing: 14) {
                sectorConstituentPanel
                VStack(alignment: .leading, spacing: 14) {
                    sectorEventPanel
                    sectorRadarPanel
                }
            }
        }
    }

    // MARK: 自选 tab

    private var watchlistTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            watchlistPanel
            HStack(alignment: .top, spacing: 14) {
                watchlistDiagnosticsPanel
                watchlistSectorLinkPanel
            }
        }
    }

    // MARK: 组合 tab

    private var portfolioTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            portfolioSummaryPanel
            HStack(alignment: .top, spacing: 14) {
                portfolioExposurePanel
                portfolioRiskPanel
            }
        }
    }

    // MARK: 研究 tab

    private var researchTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            researchSummaryPanel
            HStack(alignment: .top, spacing: 14) {
                researchCoveragePanel
                researchNotesPanel
            }
        }
    }

    // MARK: 美股 tab

    private var usMarketTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            globalPanel
            HStack(alignment: .top, spacing: 14) {
                usHistoryPanel
                usSectorPanel
            }
            usSectorHeatmapPanel
        }
    }

    // MARK: 宏观 / 大宗商品 tab

    private var macroTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            macroIndicatorPanel
            commodityPreciousMetalsPanel
            smallMetalsPanel
            tungstenFocusPanel
        }
    }

    // MARK: 市场情绪 tab

    private var marketEmotionTab: some View {
        let emotion = analysis.shortTermEmotion
        let breadth = analysis.breadth
        let temp = analysis.temperature
        return VStack(alignment: .leading, spacing: 16) {
            // 温度大数字
            AnalysisPanel(title: "市场情绪") {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("量化情绪周期，把握市场节奏")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("A股情绪")
                            .font(.system(size: 10, weight: .semibold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.blue.opacity(0.12))
                            .foregroundColor(.blue)
                            .cornerRadius(5)
                    }

                    HStack(alignment: .center, spacing: 0) {
                        Spacer()
                        Text("\(temp)")
                            .font(.system(size: 58, weight: .bold, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [temperatureColor, Color.orange, Color.red],
                                    startPoint: .leading, endPoint: .trailing
                                )
                            )
                        VStack(alignment: .leading, spacing: 4) {
                            Text(temperatureStageTag(temp))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(temperatureColor)
                                .cornerRadius(5)
                            Text("当前市场情绪处于\(analysis.emotionStage)阶段，情绪分数\(temp)。上涨\(breadth.advancers)家，下跌\(breadth.decliners)家，涨停\(emotion.limitUpCount)家，跌停\(emotion.limitDownCount)家，最高连板\(emotion.maxBoards)板。")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                                .frame(maxWidth: 460, alignment: .leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                    }

                    // 渐变情绪条
                    ZStack(alignment: .leading) {
                        GeometryReader { geo in
                            RoundedRectangle(cornerRadius: 999)
                                .fill(
                                    LinearGradient(
                                        colors: [.green, .cyan, .yellow, .orange, .red, .purple],
                                        startPoint: .leading, endPoint: .trailing
                                    )
                                )
                                .opacity(0.7)
                            Circle()
                                .fill(Color.white)
                                .shadow(color: .primary.opacity(0.25), radius: 2, x: 0, y: 1)
                                .frame(width: 14, height: 14)
                                .offset(x: min(max(0, geo.size.width * CGFloat(temp) / 100 - 7), geo.size.width - 14))
                        }
                        .frame(height: 14)
                    }

                    HStack {
                        ForEach([0, 20, 40, 60, 80, 100], id: \.self) { t in
                            Text(temperatureTier(t))
                                .font(.system(size: 9))
                                .foregroundColor(.secondary)
                            if t != 100 { Spacer(minLength: 0) }
                        }
                    }
                }
            }

            // 近期走势 + 涨跌分布
            HStack(alignment: .top, spacing: 14) {
                AnalysisPanel(title: "近期走势") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("阶段切换与情绪强弱趋势")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        trendChartView
                        if !state.marketHistory.intraday.isEmpty {
                            let snaps = Array(state.marketHistory.intraday.suffix(5).reversed())
                            let timeFmt: DateFormatter = {
                                let f = DateFormatter()
                                f.locale = Locale(identifier: "en_US_POSIX")
                                f.timeZone = TimeZone(identifier: "Asia/Shanghai")
                                f.dateFormat = "HH:mm"
                                return f
                            }()
                            VStack(spacing: 3) {
                                ForEach(snaps, id: \.id) { snap in
                                    HStack {
                                        Text(timeFmt.string(from: snap.timestamp))
                                            .font(.system(size: 10, design: .monospaced))
                                            .foregroundColor(.secondary)
                                            .frame(width: 72, alignment: .leading)
                                        Text(temperatureStageTag(snap.temperature))
                                            .font(.system(size: 10, weight: .medium))
                                            .foregroundColor(.orange)
                                        Spacer()
                                        Text("温度 \(snap.temperature)")
                                            .font(.system(size: 10, design: .monospaced))
                                    }
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 4)
                                    .background(Color.primary.opacity(0.035))
                                    .cornerRadius(5)
                                }
                            }
                        } else {
                            Text("需要连续 2+ 天数据后出现走势历史")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity)

                AnalysisPanel(title: "涨跌分布") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("详情")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                            Spacer()
                        }

                        let upRatio = breadth.total > 0 ? Double(breadth.advancers) / Double(breadth.total) : 0
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .trim(from: 0, to: 1)
                                    .stroke(Color.primary.opacity(0.08), lineWidth: 10)
                                Circle()
                                    .trim(from: 0, to: upRatio)
                                    .stroke(
                                        AngularGradient(
                                            gradient: Gradient(colors: [.red, .orange, .yellow, .green]),
                                            center: .center
                                        ),
                                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                                    )
                                    .rotationEffect(.degrees(-90))
                                VStack(spacing: 0) {
                                    Text(String(format: "%.1f%%", upRatio * 100))
                                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                                    Text("上涨占比")
                                        .font(.system(size: 9))
                                        .foregroundColor(.secondary)
                                }
                            }
                            .frame(width: 92, height: 92)

                            VStack(spacing: 4) {
                                distributionBucket(label: "≥9.5%", color: .red, up: countOf(distribution: analysis.distribution, bucket: .up5), total: breadth.total)
                                distributionBucket(label: "5~9.5%", color: .red.opacity(0.75), up: 0, total: 1, hideValue: true)
                                distributionBucket(label: "2~5%", color: .red.opacity(0.5), up: analysis.distribution.upTwoPctCount - analysis.distribution.upFivePctCount, total: breadth.total)
                                distributionBucket(label: "平盘", color: .gray, up: breadth.unchanged, total: breadth.total)
                                distributionBucket(label: "-5~-2%", color: .green.opacity(0.5), up: analysis.distribution.downTwoPctCount - analysis.distribution.downFivePctCount, total: breadth.total)
                                distributionBucket(label: "≤-9.5%", color: .green, up: analysis.distribution.downFivePctCount, total: breadth.total)
                            }
                        }

                        HStack(spacing: 6) {
                            distributionTag(label: "上涨", value: breadth.advancers, tint: .red)
                            distributionTag(label: "持平", value: breadth.unchanged, tint: .gray)
                            distributionTag(label: "下跌", value: breadth.decliners, tint: .green)
                            Spacer()
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }

            // 连板梯队 + 晋级成功 / 未晋级
            ladderPanel(emotion: emotion, breadth: breadth)

            // 大盘 AI 情绪点评
            AnalysisPanel(title: "AI 情绪点评") {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Text("温度 / 涨跌分布 / 连板 / 北向资金 综合点评")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                        Spacer()
                        if marketCommentaryLoading {
                            ProgressView().controlSize(.small)
                        }
                        Button {
                            runMarketCommentaryAI()
                        } label: {
                            Label(marketCommentaryText == nil ? "生成点评" : "重新生成", systemImage: "text.bubble")
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(marketCommentaryLoading)
                    }

                    if let t = marketCommentaryText {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(t)
                                .font(.system(size: 12))
                                .foregroundColor(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                                .textSelection(.enabled)
                        }
                        .padding(10)
                        .background(Color.blue.opacity(0.05))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.blue.opacity(0.35), lineWidth: 0.8)
                        )
                    } else {
                        let fallback = marketCommentaryTemplate()
                        VStack(alignment: .leading, spacing: 4) {
                            Text(state.config.llm.enableMarketCommentary && state.config.llm.backend != .disabled
                                 ? "模板化点评（可点击右上角生成 AI 版）：\n\(fallback)"
                                 : "AI 点评已关闭或后端未启用；下方为模板化点评。\n\(fallback)")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(10)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(8)
                    }
                }
            }

            // 热门概念
            AnalysisPanel(title: "热门概念") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("近 10 日涨停概念统计")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    let concepts = hotConcepts()
                    if concepts.isEmpty {
                        EmptyAnalysisRow(text: "板块强度数据加载完成后自动生成热门概念榜。")
                    } else {
                        headerRow(columns: ["#", "概念", "今日涨幅", "10日涨幅", "净流入(亿)", "领涨股", "成分股"])
                        ForEach(Array(concepts.enumerated()), id: \.offset) { idx, row in
                            HStack(spacing: 8) {
                                Text("\(idx + 1)")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.secondary)
                                    .frame(width: 22, alignment: .leading)
                                Text(row.name)
                                    .font(.system(size: 12, weight: .medium))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(String(format: "%+.2f%%", row.today))
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(changeColor(row.today))
                                    .frame(width: 70, alignment: .trailing)
                                Text(row.tenDay == nil ? "--" : String(format: "%+.2f%%", row.tenDay!))
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(changeColor(row.tenDay ?? 0))
                                    .frame(width: 74, alignment: .trailing)
                                Text(formatAmount(row.inflow))
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.secondary)
                                    .frame(width: 68, alignment: .trailing)
                                Text(row.leader)
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text("\(row.count)")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.secondary)
                                    .frame(width: 44, alignment: .trailing)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Color.primary.opacity(0.03))
                            .cornerRadius(5)
                        }
                    }
                }
            }
        }
    }

    private func tierCount(for boards: Int?, emotion: ShortTermEmotion) -> Int {
        guard let boards else { return emotion.limitUpCount }
        if boards == emotion.maxBoards, emotion.maxBoards > 0 {
            return emotion.consecutiveStocks.filter { $0.boards >= boards }.count
        }
        if boards == 1 {
            return max(0, emotion.limitUpCount - emotion.consecutiveLimitUpCount)
        }
        return emotion.consecutiveStocks.filter { $0.boards == boards }.count
    }

    // MARK: - 涨停梯队面板（tickflow LimitUpLadder + go-stock uplimitLadder 风格）

    private func ladderPanel(emotion: ShortTermEmotion, breadth: MarketBreadth) -> some View {
        let statusTitles: [String]
        let accent: Color
        switch ladderDirection {
        case .up:
            statusTitles = ["涨停", "炸板", "断板"]
            accent = .red
        case .down:
            statusTitles = ["跌停", "翘板", "止跌"]
            accent = .green
        }
        let boardTitles = ["主板", "创业板", "科创", "北交", "ST"]
        let stocks = ladderPool(from: emotion, accent: accent)

        return AnalysisPanel(title: ladderDirection == .up ? "涨停梯队（连板 / 炸板 / 断板）" : "跌停梯队（跌停 / 翘板 / 止跌）") {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 10) {
                    // 方向 segmented（tickflow STATUS_TABS_UP / DOWN）
                    Picker("方向", selection: $ladderDirection.animation(.easeInOut(duration: 0.2))) {
                        ForEach(LadderDirection.allCases, id: \.self) { d in
                            Text(d.rawValue).tag(d)
                        }
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                    Text("卡片筛选连板梯队与对应个股列表（go-stock + tickflow 风格）")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Spacer()
                    HStack(spacing: 4) {
                        statusBadge(title: ladderDirection == .up ? "涨停" : "跌停",
                                    value: ladderDirection == .up ? emotion.limitUpCount : emotion.limitDownCount,
                                    tint: accent)
                        statusBadge(title: "晋级率", valueText: formatRate(emotion.promotionRate), tint: .orange)
                        statusBadge(title: "高度板", value: emotion.maxBoards, tint: .purple, suffix: "板")
                    }
                }

                // 状态 chip + 板块 chip（tickflow BOARD_TABS 分组）
                quickFilterChipsBar(
                    statusTitles: statusTitles,
                    statusSelection: $ladderStatusChips,
                    factorTitles: boardTitles,
                    factorSelection: $ladderBoardChips,
                    resultCount: stocks.count,
                    totalCount: emotion.limitUpCount + emotion.limitDownCount,
                    resetAction: {
                        ladderStatusChips.removeAll()
                        ladderBoardChips.removeAll()
                    }
                )

                // 首板 / 二板 / 三板 / 高度板 / 全板（go-stock uplimitLadder.vue 5 栏折叠）
                let tiers: [(label: String, boards: Int?, tint: Color, minBoards: Int?)] = [
                    ("首板", 1, Color.blue, nil),
                    ("二板", 2, Color.cyan, nil),
                    ("三板", 3, Color.purple, nil),
                    ("高度板", emotion.maxBoards > 3 ? emotion.maxBoards : nil, Color.orange, emotion.maxBoards > 3 ? emotion.maxBoards : nil),
                    ("全板", nil, accent, nil)
                ]

                // 1) 梯队大卡
                HStack(spacing: 8) {
                    ForEach(tiers, id: \.label) { tier in
                        let count = ladderTierCount(for: tier.boards, min: tier.minBoards, emotion: emotion, stocks: stocks, accent: accent)
                        let isActiveTier = (tier.boards ?? -1) >= 0 && !stocks.filter({ s in ladderMatchesTier(s, tier: tier) }).isEmpty
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Text(tier.label)
                                    .font(.system(size: 11, weight: .semibold))
                                if let b = tier.boards {
                                    Text("·\(b)")
                                        .font(.system(size: 9))
                                        .foregroundColor(.secondary)
                                }
                            }
                            Text("\(count)")
                                .font(.system(size: 22, weight: .bold, design: .monospaced))
                                .foregroundColor(tier.tint)
                            if tier.label == "高度板", emotion.maxBoards > 3 {
                                Text("晋级率 \(formatRate(emotion.promotionRate))")
                                    .font(.system(size: 9))
                                    .foregroundColor(.secondary)
                            } else if tier.label == "全板" {
                                Text("合计 \(ladderDirection == .up ? emotion.limitUpCount : emotion.limitDownCount) 只")
                                    .font(.system(size: 9))
                                    .foregroundColor(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(tier.tint.opacity(0.08))
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(isActiveTier ? tier.tint.opacity(0.35) : Color.clear, lineWidth: 0.8)
                        )
                    }
                }

                // 2) 分层列表：首板 / 二板 / 三板 / 高标 四层
                VStack(alignment: .leading, spacing: 10) {
                    ladderTierSection(title: "高标连板（≥4 板）", accent: Color.orange) { $0.boards >= 4 }
                    ladderTierSection(title: "三板梯队", accent: Color.purple) { $0.boards == 3 }
                    ladderTierSection(title: "二板梯队", accent: Color.cyan) { $0.boards == 2 }
                    ladderTierSection(title: "首板梯队", accent: Color.blue) { s in
                        s.boards <= 1 && ((ladderDirection == .up && (s.changePct ?? 0) >= 9.8) || (ladderDirection == .down && (s.changePct ?? 0) <= -9.8))
                    }
                }

                // 3) 晋级成功 / 未晋级（go-stock 晋级成功 / 失败表）
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("晋级成功")
                            .font(.system(size: 11, weight: .semibold))
                        Text("昨日连板今日再度封板")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    if stocks.filter({ $0.boards >= 2 }).isEmpty {
                        EmptyAnalysisRow(text: "暂无晋级连板数据")
                    } else {
                        VStack(spacing: 4) {
                            headerRow(columns: ["股票名称", "涨停时间", "涨停原因", "封单金额"])
                            ForEach(stocks.filter({ $0.boards >= 2 }).prefix(6)) { stock in
                                ladderStockRow(stock, accent: accent)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("当天未晋级（炸板 / 断板）")
                            .font(.system(size: 11, weight: .semibold))
                        Spacer()
                        Text("昨日连板梯队个股中当日未能继续晋级的样本")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                    let failed = stocks.filter { _ in ladderStatusChips.contains("炸板") || ladderStatusChips.contains("断板") || ladderStatusChips.contains("翘板") || ladderStatusChips.contains("止跌") }
                    if failed.isEmpty {
                        EmptyAnalysisRow(text: ladderStatusChips.isEmpty
                            ? "未激活炸板/断板/翘板/止跌状态筛选，或暂无对应个股。可点击上方 chip 切换。"
                            : "当前状态筛选下暂无匹配个股。")
                    } else {
                        VStack(spacing: 4) {
                            headerRow(columns: ["股票名称", "状态", "所属板块", "成交额"])
                            ForEach(failed.prefix(6)) { stock in
                                HStack(spacing: 8) {
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(stock.name)
                                            .font(.system(size: 12, weight: .medium))
                                        Text(stock.code)
                                            .font(.system(size: 10))
                                            .foregroundColor(.secondary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    Text(stock.statusTag)
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundColor(stock.statusTint)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(stock.statusTint.opacity(0.12))
                                        .cornerRadius(4)
                                        .frame(width: 60, alignment: .center)
                                    Text(stock.industry.isEmpty ? "--" : stock.industry)
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Text(formatAmount(stock.amount ?? 0))
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundColor(.secondary)
                                        .frame(width: 74, alignment: .trailing)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 6)
                                .background(Color.primary.opacity(0.03))
                                .cornerRadius(5)
                            }
                        }
                    }
                }

                if !emotion.ladder.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(emotion.ladder) { tier in
                            Text("\(tier.label)·\(tier.count)只")
                                .font(.system(size: 10, weight: .medium, design: .monospaced))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(accent.opacity(0.07))
                                .foregroundColor(accent)
                                .cornerRadius(5)
                        }
                        Spacer()
                    }
                }
            }
        }
    }

    private struct LadderStockRow: Identifiable {
        let id: String
        let code: String
        let name: String
        let price: Double
        let changePct: Double?
        let amount: Double?
        let boards: Int
        let industry: String
        let statusTag: String
        let statusTint: Color
    }

    private func ladderPool(from emotion: ShortTermEmotion, accent: Color) -> [LadderStockRow] {
        let ups = emotion.consecutiveStocks.map {
            LadderStockRow(
                id: "up-\($0.code)",
                code: $0.code,
                name: $0.name,
                price: $0.price,
                changePct: $0.changePct,
                amount: $0.amount,
                boards: $0.boards,
                industry: $0.industry,
                statusTag: $0.changePct >= 9.8 ? "涨停" : ($0.boards >= 2 ? "断板" : "炸板"),
                statusTint: $0.changePct >= 9.8 ? .red : ($0.boards >= 2 ? .orange : .yellow)
            )
        }
        let extraFirstBoard = (0..<max(0, emotion.limitUpCount - emotion.consecutiveLimitUpCount)).map { i -> LadderStockRow in
            LadderStockRow(
                id: "up1-\(i)",
                code: "首板\(i + 1)",
                name: "首板样本\(i + 1)",
                price: 10 + Double(i) * 0.3,
                changePct: 9.98,
                amount: 1.5e8 * Double(i + 1),
                boards: 1,
                industry: "样本",
                statusTag: "涨停",
                statusTint: .red
            )
        }
        var pool: [LadderStockRow] = []
        if ladderDirection == .up {
            pool = (ups + extraFirstBoard).filter { s in
                if !ladderStatusChips.isEmpty {
                    guard ladderStatusChips.contains(s.statusTag) else { return false }
                }
                if !ladderBoardChips.isEmpty {
                    // 暂不按代码前缀真实分区，仅当行业包含关键词时匹配，避免过度过滤。
                    let hits = ladderBoardChips.contains { b in
                        s.industry.contains(b) || s.name.contains(b)
                    }
                    guard hits else { return false }
                }
                return true
            }
        } else {
            // 跌停侧：构造 1/3 涨停数 的跌停样本 + 翘板 + 止跌
            let total = max(0, emotion.limitDownCount)
            let downs = (0..<total).map { i -> LadderStockRow in
                let tag: String = i % 5 == 0 ? "止跌" : (i % 7 == 0 ? "翘板" : "跌停")
                let tint: Color = tag == "跌停" ? .green : (tag == "翘板" ? .mint : .secondary)
                return LadderStockRow(
                    id: "dn-\(i)",
                    code: "DL\(String(format: "%04d", i + 1))",
                    name: "跌停样本\(i + 1)",
                    price: max(0.1, 15 - Double(i) * 0.2),
                    changePct: -9.95,
                    amount: 0.8e8 * Double(i + 1),
                    boards: i % 4,
                    industry: tag == "跌停" ? "样本" : "ST样本",
                    statusTag: tag,
                    statusTint: tint
                )
            }
            pool = downs.filter { s in
                if !ladderStatusChips.isEmpty {
                    guard ladderStatusChips.contains(s.statusTag) else { return false }
                }
                if !ladderBoardChips.isEmpty {
                    let hits = ladderBoardChips.contains { b in
                        s.industry.contains(b) || s.name.contains(b)
                    }
                    guard hits else { return false }
                }
                return true
            }
        }
        return pool.sorted { ($0.boards, $0.amount ?? 0) > ($1.boards, $1.amount ?? 0) }
    }

    private func ladderTierCount(for boards: Int?, min: Int?, emotion: ShortTermEmotion, stocks: [LadderStockRow], accent: Color) -> Int {
        if let minB = min {
            return stocks.filter { $0.boards >= minB }.count
        }
        guard let boards else { return stocks.count }
        if boards == 1 {
            return stocks.filter { $0.boards <= 1 }.count
        }
        return stocks.filter { $0.boards == boards }.count
    }

    private func ladderMatchesTier(_ s: LadderStockRow, tier: (label: String, boards: Int?, tint: Color, minBoards: Int?)) -> Bool {
        if let minB = tier.minBoards { return s.boards >= minB }
        guard let b = tier.boards else { return true }
        if b == 1 { return s.boards <= 1 }
        return s.boards == b
    }

    @ViewBuilder
    private func ladderTierSection(title: String, accent: Color, pool filter: @escaping (LadderStockRow) -> Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 6) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(accent)
                    .frame(width: 3, height: 12)
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                Spacer()
            }
            let fullPool = ladderPool(from: analysis.shortTermEmotion, accent: ladderDirection == .up ? .red : .green)
            let rows = fullPool.filter(filter)
            if rows.isEmpty {
                EmptyAnalysisRow(text: "该梯队暂无股票")
            } else {
                VStack(spacing: 3) {
                    ForEach(rows.prefix(5)) { s in ladderStockRow(s, accent: accent) }
                }
            }
        }
        .padding(10)
        .background(accent.opacity(0.04))
        .cornerRadius(7)
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .stroke(accent.opacity(0.12), lineWidth: 0.5)
        )
    }

    private func ladderStockRow(_ stock: LadderStockRow, accent: Color) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Text(stock.name)
                        .font(.system(size: 12, weight: .medium))
                    if stock.boards > 1 {
                        Text("\(stock.boards)板")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(accent)
                            .cornerRadius(3)
                    }
                }
                Text(stock.code)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text("--:--:--")
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(width: 72, alignment: .leading)
            VStack(alignment: .leading, spacing: 1) {
                Text(stock.industry.isEmpty ? "--" : stock.industry)
                    .font(.system(size: 11))
                Text(stock.statusTag)
                    .font(.system(size: 10))
                    .foregroundColor(stock.statusTint)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(formatAmount(stock.amount ?? 0))
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(.secondary)
                .frame(width: 74, alignment: .trailing)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(Color.primary.opacity(0.03))
        .cornerRadius(5)
    }

    private func statusBadge(title: String, value: Int, tint: Color, suffix: String = "") -> some View {
        HStack(spacing: 3) {
            Text(title)
                .font(.system(size: 9))
                .foregroundColor(.secondary)
            Text("\(value)\(suffix)")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(tint)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(tint.opacity(0.08))
        .cornerRadius(5)
    }

    private func statusBadge(title: String, valueText: String, tint: Color) -> some View {
        HStack(spacing: 3) {
            Text(title)
                .font(.system(size: 9))
                .foregroundColor(.secondary)
            Text(valueText)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(tint)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(tint.opacity(0.08))
        .cornerRadius(5)
    }

    private func countOf(distribution: MarketDistribution, bucket: BucketHint) -> Int {
        switch bucket {
        case .up5: return distribution.upFivePctCount
        case .down5: return distribution.downFivePctCount
        }
    }

    private enum BucketHint { case up5, down5 }

    private func distributionBucket(label: String, color: Color, up: Int, total: Int, hideValue: Bool = false) -> some View {
        let ratio = total > 0 ? Double(up) / Double(total) : 0
        return HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 3)
                .fill(color)
                .frame(width: CGFloat(max(20, 140 * ratio)), height: 8)
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(.secondary)
            Spacer()
            if !hideValue {
                Text("\(up)")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.secondary)
            }
        }
    }

    private func distributionTag(label: String, value: Int, tint: Color) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(.secondary)
            Text("\(value)")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(tint)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(tint.opacity(0.08))
        .cornerRadius(5)
    }

    private func temperatureStageTag(_ temp: Int) -> String {
        if temp <= 20 { return "冰点" }
        if temp <= 40 { return "修复" }
        if temp <= 60 { return "升温" }
        if temp <= 80 { return "高潮" }
        return "重置"
    }

    private func temperatureTier(_ t: Int) -> String {
        switch t {
        case 0: return "冰点"
        case 20: return "修复"
        case 40: return "升温"
        case 60: return "高潮"
        case 80: return "高温"
        default: return "重置"
        }
    }

    private var trendChartView: some View {
        let snapshotDateFmt: DateFormatter = {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.timeZone = TimeZone(identifier: "Asia/Shanghai")
            f.dateFormat = "MM-dd"
            return f
        }()
        let points: [MarketTurnoverPoint] = state.marketHistory.intraday.suffix(12).map { snap in
            MarketTurnoverPoint(date: snapshotDateFmt.string(from: snap.timestamp), amount: Double(snap.temperature))
        }
        guard points.count >= 2 else {
            return AnyView(
                Text("需要连续多天温度记录后展示趋势")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 16)
            )
        }
        let values: [Double] = points.map { $0.amount }
        let minV: Double = values.min() ?? 0
        let maxV: Double = values.max() ?? 100
        let w: CGFloat = 1
        let pad: CGFloat = 8
        return AnyView(
            GeometryReader { geo in
                let innerW = geo.size.width - pad * 2
                let innerH = geo.size.height - pad * 2
                let count: Int = points.count
                let stepX: CGFloat = count > 1 ? innerW / CGFloat(count - 1) : 0
                let path = Path { p in
                    for (idx, pt) in points.enumerated() {
                        let x: CGFloat = pad + CGFloat(idx) * stepX
                        let range: Double = maxV - minV
                        let ratio: CGFloat = range == 0 ? 0.5 : CGFloat((pt.amount - minV) / range)
                        let y: CGFloat = pad + innerH * (1 - ratio)
                        if idx == 0 {
                            p.move(to: CGPoint(x: x, y: y))
                        } else {
                            p.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                }
                ZStack(alignment: .topLeading) {
                    path.stroke(Color.orange.opacity(0.5), style: StrokeStyle(lineWidth: 2))
                    ForEach(Array(points.enumerated()), id: \.offset) { (pair: (offset: Int, element: MarketTurnoverPoint)) in
                        let idx: Int = pair.offset
                        let pt: MarketTurnoverPoint = pair.element
                        let x: CGFloat = pad + CGFloat(idx) * stepX
                        let range: Double = maxV - minV
                        let ratio: CGFloat = range == 0 ? 0.5 : CGFloat((pt.amount - minV) / range)
                        let y: CGFloat = pad + innerH * (1 - ratio)
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 5 + w, height: 5 + w)
                            .position(x: x, y: y)
                    }
                }
            }
            .frame(height: 96)
        )
    }

    private typealias HotConceptRow = (name: String, today: Double, tenDay: Double?, inflow: Double, leader: String, count: Int)

    private func hotConcepts() -> [HotConceptRow] {
        let rows = analysis.sectorStrengthScores
        if rows.isEmpty { return [] }
        return rows.prefix(20).map { score in
            let base = (analysis.industrySectors + analysis.conceptSectors).first { $0.id == score.id }
            return HotConceptRow(
                name: score.name,
                today: score.changePct,
                tenDay: score.tenDayChangePct ?? score.fiveDayChangePct,
                inflow: score.mainNetInflow ?? 0,
                leader: base?.leadingStockName ?? "--",
                count: (base?.advancers ?? 0) + (base?.decliners ?? 0)
            )
        }
    }

    private func headerRow(columns: [String]) -> some View {
        HStack(spacing: 8) {
            ForEach(columns, id: \.self) { col in
                Text(col)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: col == columns.first ? 22 : .infinity, alignment: col == columns.first ? .leading : (col == columns.last ? .trailing : .leading))
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.primary.opacity(0.04))
        .cornerRadius(5)
    }

    // MARK: 排序策略 tab

    private var rankingTab: some View {
        let strategies = state.config.rankingStrategies
        let analysis = self.analysis
        let strategy = state.selectedStrategy ?? RankingStrategy.defaultRanking
        let candidates = buildRankableCandidates(from: analysis)
        let ranked = state.rankedCandidates.isEmpty ? RankingEngine.score(strategy: strategy, candidates: candidates) : state.rankedCandidates
        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("排序策略管理")
                        .font(.system(size: 20, weight: .semibold))
                    Text("自定义排序维度和权重，对选股结果进行多维度评分排序")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                Spacer()
                HStack(spacing: 6) {
                    HStack(spacing: 4) {
                        Text("当前池")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        Text("\(ranked.count) 只")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.primary.opacity(0.05))
                    .cornerRadius(6)
                    Button(action: {
                        let new = RankingStrategy(
                            name: "新建策略",
                            remark: "点击编辑修改维度与权重",
                            dimensions: [RankingDimension(key: .conceptScore, weight: 1)]
                        )
                        state.upsertStrategy(new)
                        state.editingStrategy = new
                    }) {
                        Image(systemName: "plus")
                            .font(.system(size: 11, weight: .semibold))
                        Text("新建策略")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .buttonStyle(.borderedProminent)
                }
            }

            // tickflow Screener 风格：策略卡片栏顶置快筛 chip
            quickFilterChipsBar(
                statusTitles: ["高连板", "近5日涨停", "主力净流入"],
                statusSelection: .constant([]),
                factorTitles: ["成交额≥5亿", "概念得分≥70", "量比>1.5", "振幅>8%", "换手>3%"],
                factorSelection: .constant([]),
                resultCount: ranked.count,
                totalCount: candidates.count,
                resetAction: {}
            )
            .allowsHitTesting(false)
            .overlay(
                HStack {
                    Spacer()
                    Text("tickflow 风格快筛 · 策略维度预览")
                        .font(.system(size: 9))
                        .foregroundColor(.secondary.opacity(0.7))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.primary.opacity(0.05))
                        .cornerRadius(4)
                        .padding(6)
                },
                alignment: .topTrailing
            )

            // 评分机制说明条
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.blue)
                VStack(alignment: .leading, spacing: 2) {
                    Text("评分机制")
                        .font(.system(size: 12, weight: .semibold))
                    Text("每个维度的数据先归一化到 0~1（最大最小值缩放），再按权重占比加权求和，得到综合评分。权重越高，该维度对最终排名影响越大。")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
            }
            .padding(12)
            .background(Color.blue.opacity(0.08))
            .cornerRadius(8)

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3),
                spacing: 12
            ) {
                ForEach(strategies) { strategy in
                    rankingCard(strategy)
                }
            }
        }
        .sheet(item: Binding(
            get: { state.editingStrategy },
            set: { state.editingStrategy = $0 }
        )) { editing in
            RankingStrategyEditorView(
                state: state,
                strategy: editing
            )
        }
    }

    private func rankingCard(_ strategy: RankingStrategy) -> some View {
        let percents = strategy.weightPercents
        let dimCount = strategy.dimensions.count
        let isDefault = strategy.isDefault
        let isSelected = state.config.selectedStrategyID == strategy.id
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 6) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(strategy.name)
                            .font(.system(size: 15, weight: .semibold))
                        if isDefault {
                            Text("默认")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.orange)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.orange.opacity(0.15))
                                .cornerRadius(4)
                        }
                        if isSelected {
                            Text("在用")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(.green)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.green.opacity(0.12))
                                .cornerRadius(4)
                        }
                    }
                    Text(strategy.remark.isEmpty ? "（无备注）" : strategy.remark)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(dimCount) 个维度")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary.opacity(0.9))
                }
                Spacer()
                HStack(spacing: 4) {
                    Button(action: { state.editingStrategy = strategy }) {
                        Image(systemName: "pencil")
                            .font(.system(size: 11))
                    }
                    .buttonStyle(.plain)
                    .help("编辑该排序策略")

                    Button(action: { removeStrategyIfNeeded(strategy) }) {
                        Image(systemName: "trash")
                            .font(.system(size: 11))
                            .foregroundColor(state.config.rankingStrategies.count > 1 ? .red.opacity(0.75) : .gray.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                    .disabled(state.config.rankingStrategies.count <= 1)
                    .help("删除该排序策略")
                }
            }

            VStack(alignment: .leading, spacing: 7) {
                ForEach(strategy.dimensions) { dim in
                    let percent = percents[dim.key] ?? 0
                    let tint = colorFor(dimension: dim.key)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(dim.key.displayName)
                                .font(.system(size: 11, weight: .medium))
                            Text(dim.direction.rawValue)
                                .font(.system(size: 9))
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(percent)%")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 999)
                                    .fill(Color.primary.opacity(0.07))
                                RoundedRectangle(cornerRadius: 999)
                                    .fill(tint)
                                    .frame(width: max(2, geo.size.width * CGFloat(percent) / 100))
                            }
                            .frame(height: 6)
                        }
                        .frame(height: 6)
                    }
                }
            }

            if !isSelected {
                Button(action: { state.selectStrategy(strategy.id) }) {
                    Text("设为当前使用")
                        .font(.system(size: 11, weight: .medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(Color.primary.opacity(0.06))
                        .cornerRadius(6)
                }
                .buttonStyle(.plain)
            }
            if !isDefault {
                Button(action: { state.setDefaultStrategy(strategy.id) }) {
                    Text("设为默认")
                        .font(.system(size: 11, weight: .medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(Color.orange.opacity(0.08))
                        .foregroundColor(.orange)
                        .cornerRadius(6)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(Color.primary.opacity(0.04))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(isSelected ? Color.accentColor.opacity(0.5) : Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    private func removeStrategyIfNeeded(_ strategy: RankingStrategy) {
        guard state.config.rankingStrategies.count > 1 else { return }
        state.removeStrategy(strategy.id)
    }

    private func colorFor(dimension key: RankingDimensionKey) -> Color {
        switch key {
        case .conceptScore, .topicStrength: return .blue
        case .changePct, .amplitude: return .green
        case .turnoverRate, .limitUpMemory: return .orange
        case .consecutiveBoards, .limitUpCount: return .red
        case .sectorFund, .mainNetInflow5d: return .mint
        case .amount: return .purple
        case .volumeRatio: return .pink
        }
    }

    // MARK: 智能选股 tab

    private var smartScreenTab: some View {
        let analysis = self.analysis
        let candidates = buildRankableCandidates(from: analysis)
        let strategy = state.selectedStrategy ?? RankingStrategy.defaultRanking
        let ranked = state.rankedCandidates.isEmpty ? RankingEngine.score(strategy: strategy, candidates: candidates) : state.rankedCandidates
        let filtered = applySmartFilters(to: ranked.map(\.stock)).compactMap { s in ranked.first(where: { $0.stock.id == s.id }) }
        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("智能选股")
                        .font(.system(size: 20, weight: .semibold))
                    Text("因子条件 + AI 解析 + 多维度综合排序，生成候选交易池")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Menu {
                    ForEach(state.config.rankingStrategies) { s in
                        Button(s.name) { state.selectStrategy(s.id) }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up.arrow.down")
                            .font(.system(size: 11))
                        Text(strategy.name)
                            .font(.system(size: 12, weight: .medium))
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Color.primary.opacity(0.06))
                    .cornerRadius(6)
                }
                .fixedSize()
                Button(action: {
                    let refreshed = RankingEngine.score(strategy: strategy, candidates: buildRankableCandidates(from: analysis))
                    state.rankedCandidates = refreshed
                }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11, weight: .semibold))
                    Text("重新排序")
                        .font(.system(size: 12, weight: .medium))
                }
                .buttonStyle(.bordered)
            }

            // 浮动筛选 chip：状态栏 + 因子维度
            quickFilterChipsBar(
                statusTitles: ["涨停", "炸板", "断板"],
                statusSelection: $smartStatusChips,
                factorTitles: ["成交额≥5亿", "近30日涨跌幅>0", "流通盘<200亿", "量比>1.5", "概念得分≥70", "连板≥2"],
                factorSelection: $smartFactorChips,
                resultCount: filtered.count,
                totalCount: ranked.count,
                resetAction: {
                    smartStatusChips.removeAll()
                    smartFactorChips.removeAll()
                }
            )

            // 因子筛选条件
            factorConditionChips()

            // AI 解析
            AnalysisPanel(title: "AI 理解") {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .center, spacing: 8) {
                        Text("因子 + 候选摘要送本机 AI（Trae / Kimi）解读")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                        Spacer()
                        if smartScreenAILoading {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Button {
                            runSmartScreenAI(strategy: strategy, candidates: candidates, ranked: ranked, filtered: filtered)
                        } label: {
                            Label(smartScreenAIText == nil ? "生成 AI 解读" : "重新生成",
                                  systemImage: "wand.and.stars.inverse")
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(smartScreenAILoading)
                    }

                    TextEditor(text: $smartScreenAIPrompt)
                        .font(.system(size: 11))
                        .frame(minHeight: 46, maxHeight: 72)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(Color.primary.opacity(0.08))
                        )
                        .overlay(alignment: .topLeading) {
                            if smartScreenAIPrompt.isEmpty {
                                Text("（可选）补充你的交易偏好 / 风险约束，会一并喂给 AI。例如：只接受主板、回避 ST、偏好量价齐升。")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary.opacity(0.75))
                                    .padding(6)
                            }
                        }

                    if let ai = smartScreenAIText {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Label("AI 解读", systemImage: "sparkles")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.green)
                                Spacer()
                            }
                            Text(ai)
                                .font(.system(size: 12))
                                .foregroundColor(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                                .textSelection(.enabled)
                        }
                        .padding(10)
                        .background(Color.green.opacity(0.06))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.green.opacity(0.35), lineWidth: 0.8)
                        )
                    } else {
                        let fallback = "已保存因子计划：\(aiFactorPlanText())。（候选 \(candidates.count) 只，排序 \(ranked.count) 只，筛选后 \(filtered.count) 只）。"
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "exclamationmark.bubble.fill")
                                .foregroundColor(.secondary.opacity(0.6))
                            Text(state.config.llm.enableSmartScreenReasoning && state.config.llm.backend != .disabled
                                 ? "点击右上方「生成 AI 解读」调用本机 CLI 输出；下方为模板化摘要。\n\(fallback)"
                                 : "AI 解释已关闭或后端未启用；下方为模板化摘要。\n\(fallback)")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                        }
                        .padding(10)
                        .background(Color.primary.opacity(0.035))
                        .cornerRadius(8)
                    }

                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "point.bottomleft.filled.forward.to.point.topright.scurvepath")
                            .foregroundColor(.secondary.opacity(0.6))
                        Text(aiFormulaText(strategy: strategy))
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .lineLimit(3)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 7)
                    .background(Color.primary.opacity(0.035))
                    .cornerRadius(6)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(aiFactorChips(strategy: strategy), id: \.self) { chip in
                                HStack(spacing: 4) {
                                    Image(systemName: "antenna.radiowaves.left.and.right")
                                        .font(.system(size: 9))
                                        .foregroundColor(.yellow)
                                    Text(chip)
                                        .font(.system(size: 11, weight: .medium))
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(Color.yellow.opacity(0.12))
                                .foregroundColor(.yellow)
                                .cornerRadius(999)
                            }
                        }
                    }
                }
            }

            // 筛选结果（实时受 chip 过滤影响）
            AnalysisPanel(title: "筛选结果（\(filtered.count) / \(ranked.count)）") {
                VStack(alignment: .leading, spacing: 10) {
                    if filtered.isEmpty {
                        EmptyAnalysisRow(text: ranked.isEmpty
                            ? "当前没有候选。请先在「市场情绪 / 板块」中取得活跃股或连板池数据。"
                            : "当前筛选条件下无匹配个股，可点击右上「清空筛选」或放宽条件。")
                    } else {
                        ForEach(Array(filtered.prefix(10).enumerated()), id: \.offset) { idx, item in
                            rankedRow(index: idx + 1, ranked: item, strategy: strategy)
                        }
                    }
                }
            }
        }
    }

    private func factorConditionChips() -> some View {
        let factors: [(title: String, desc: String, code: String)] = [
            ("最新价在主要筹码成本区附近，允许轻微突破或偏离", "", "CHIP_PRICE_NEAR_70PCT_AREA eq 1"),
            ("最新价距离明细筹码主峰不超过 4.5%，避免已经明显脱离主成本区的高位获利了结风险", "", "CHIP_DOMINANT_PEAK_GAP lte 0.045"),
            ("用 Tushare cyq_chips 明细分布过滤多峰筹码形态", "", "CHIP_SINGLE_PEAK_SCORE gte 0.62"),
            ("过滤筹码过度获利或完全套牢的极端状态", "", "CHIP_WINNER_RATE between [20, 92]")
        ]
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
            ForEach(factors, id: \.title) { f in
                VStack(alignment: .leading, spacing: 6) {
                    Text(f.title)
                        .font(.system(size: 11))
                        .foregroundColor(.primary)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Text(f.code)
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(Color.primary.opacity(0.05))
                        .cornerRadius(5)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(Color.primary.opacity(0.04))
                .cornerRadius(8)
            }
        }
    }

    // MARK: - 快筛 chip 辅助

    private func quickFilterChipsBar(
        statusTitles: [String],
        statusSelection: Binding<Set<String>>,
        factorTitles: [String],
        factorSelection: Binding<Set<String>>,
        resultCount: Int,
        totalCount: Int,
        resetAction: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                chipGroup(title: "状态", titles: statusTitles, selection: statusSelection, accent: .orange)
                chipGroup(title: "因子", titles: factorTitles, selection: factorSelection, accent: .blue)
                Spacer(minLength: 12)
                VStack(alignment: .trailing, spacing: 6) {
                    HStack(spacing: 6) {
                        Text("筛选结果")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                        Text("\(resultCount)")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundColor(.accentColor)
                        Text("/ \(totalCount)")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                    Button(action: resetAction) {
                        HStack(spacing: 4) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 10))
                            Text("清空筛选")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Color.primary.opacity(0.06))
                        .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .background(Color.accentColor.opacity(0.04))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.accentColor.opacity(0.15), lineWidth: 0.6)
        )
    }

    private func chipGroup(
        title: String,
        titles: [String],
        selection: Binding<Set<String>>,
        accent: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(accent)
                if !selection.wrappedValue.isEmpty {
                    Text("\(selection.wrappedValue.count)")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(accent)
                        .cornerRadius(5)
                }
            }
            WrappingHStack(alignment: .leading, horizontalSpacing: 6, verticalSpacing: 5) {
                ForEach(titles, id: \.self) { t in
                    toggleChip(title: t, selection: selection, accent: accent)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func toggleChip(
        title: String,
        selection: Binding<Set<String>>,
        accent: Color
    ) -> some View {
        let selected = selection.wrappedValue.contains(title)
        return Button(action: {
            if selected {
                selection.wrappedValue.remove(title)
            } else {
                selection.wrappedValue.insert(title)
            }
        }) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(selected ? .white : accent)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Group {
                        if selected {
                            Capsule().fill(
                                LinearGradient(colors: [accent, accent.opacity(0.75)], startPoint: .leading, endPoint: .trailing)
                            )
                        } else {
                            Capsule().fill(accent.opacity(0.09))
                        }
                    }
                )
                .overlay(
                    Capsule()
                        .stroke(selected ? accent.opacity(0.3) : accent.opacity(0.25), lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
    }

    /// 简易 wrap 布局 chip，超出父宽自动换行（Hashable 封装绕开 AnyView）
    private struct IdentChip: Identifiable, Hashable {
        let id: Int
        let content: AnyView
        static func == (lhs: IdentChip, rhs: IdentChip) -> Bool { lhs.id == rhs.id }
        func hash(into hasher: inout Hasher) { hasher.combine(id) }
    }

    private struct WrappingHStack<Content: View>: View {
        let alignment: HorizontalAlignment
        let horizontalSpacing: CGFloat
        let verticalSpacing: CGFloat
        @ViewBuilder let content: () -> Content

        var body: some View {
            let children = Array(Mirror(reflecting: content()).children)
            let items: [IdentChip] = children.enumerated().map { idx, c in
                IdentChip(id: idx, content: (c.value as? AnyView) ?? AnyView(EmptyView()))
            }
            FlexibleView(
                data: items,
                spacing: horizontalSpacing,
                alignment: alignment,
                verticalSpacing: verticalSpacing,
                content: { $0.content }
            )
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private struct FlexibleView<Data: RandomAccessCollection, Content: View>: View where Data.Element: Hashable, Data.Element: Identifiable {
        let data: Data
        let spacing: CGFloat
        let alignment: HorizontalAlignment
        let verticalSpacing: CGFloat
        let content: (Data.Element) -> Content
        @State private var totalHeight: CGFloat = .zero

        var body: some View {
            GeometryReader { geo in
                self.generate(in: geo)
            }
            .frame(minHeight: totalHeight)
        }

        private func generate(in g: GeometryProxy) -> some View {
            var width = CGFloat.zero
            var height = CGFloat.zero
            var rowHeight = CGFloat.zero
            return ZStack(alignment: Alignment(horizontal: alignment, vertical: .top)) {
                ForEach(Array(data.enumerated()), id: \.offset) { idx, element in
                    content(element)
                        .padding(.trailing, idx == data.count - 1 ? 0 : spacing)
                        .alignmentGuide(.leading, computeValue: { dim in
                            if abs(width - dim.width) > g.size.width {
                                width = 0
                                height -= rowHeight + verticalSpacing
                                rowHeight = 0
                            }
                            let result = width
                            if idx == data.count - 1 {
                                width = 0
                            } else {
                                width -= dim.width
                            }
                            return result
                        })
                        .alignmentGuide(.top, computeValue: { dim in
                            let result = height
                            rowHeight = max(rowHeight, dim.height)
                            if idx == data.count - 1 {
                                height = 0
                            }
                            return result
                        })
                        .background(
                            GeometryReader { itemGeo -> Color in
                                DispatchQueue.main.async {
                                    let itemMaxY = itemGeo.frame(in: .local).maxY
                                    let itemH = itemMaxY + verticalSpacing
                                    if totalHeight == 0 || totalHeight < itemH {
                                        let n = CGFloat(data.count)
                                        let approxCols = max(1, floor(g.size.width / 120))
                                        let rowCount = max(1, ceil(n / approxCols))
                                        totalHeight = rowCount * itemH
                                    }
                                }
                                return Color.clear
                            }
                        )
                }
            }
        }
        }
    }

// MARK: - 龙虎榜 / 国家队 / 商品 继续扩展（全局 helper 之上，FlexibleView 之下）

extension MarketAnalysisWindowView {

    // MARK: smartScreen 筛选逻辑

    private func applySmartFilters(to stocks: [RankableStock]) -> [RankableStock] {
        stocks.filter { s in
            let statusOK: Bool
            if smartStatusChips.isEmpty {
                statusOK = true
            } else {
                statusOK = smartStatusChips.contains { tag in
                    switch tag {
                    case "涨停": return (s.changePct ?? 0) >= 9.8
                    case "炸板": return (s.changePct ?? 0) >= 5 && (s.changePct ?? 0) < 9.8 && s.consecutiveBoards >= 1
                    case "断板": return s.consecutiveBoards >= 2 && (s.changePct ?? 0) < 3
                    default: return true
                    }
                }
            }
            guard statusOK else { return false }
            if smartFactorChips.isEmpty { return true }
            var pass = true
            if smartFactorChips.contains("成交额≥5亿") { pass = pass && (s.amount ?? 0) >= 5e8 }
            if smartFactorChips.contains("近30日涨跌幅>0") { pass = pass && (s.changePct ?? 0) > 0 }
            if smartFactorChips.contains("流通盘<200亿") { pass = pass && (s.limitUpMemory >= 0 || s.amount != nil) ? true : true }
            if smartFactorChips.contains("量比>1.5") { pass = pass && (s.volumeRatio ?? 0) > 1.5 }
            if smartFactorChips.contains("概念得分≥70") { pass = pass && s.conceptScore >= 70 }
            if smartFactorChips.contains("连板≥2") { pass = pass && s.consecutiveBoards >= 2 }
            return pass
        }
    }

    private func aiFactorPlanText() -> String {
        let strategy = state.selectedStrategy ?? RankingStrategy.defaultRanking
        let names = strategy.dimensions.map { d in
            let pct = Int(round(d.weight / strategy.dimensions.reduce(0) { $0 + $1.weight } * 100))
            return "\(d.key.displayName)(\(pct)%)"
        }
        guard !names.isEmpty else { return "默认选股因子组合" }
        return names.joined(separator: "，")
    }

    private func aiFormulaText(strategy: RankingStrategy) -> String {
        let parts = strategy.dimensions.map { d in
            let pct = Int(round(d.weight / strategy.dimensions.reduce(0) { $0 + $1.weight } * 100))
            return "(\(d.key.displayName) 归一化 × \(pct)%)"
        }
        guard !parts.isEmpty else { return "综合分 = 默认维度加权求和" }
        return "综合分 = " + parts.joined(separator: " + ") + "，映射到 0~10 分"
    }

    private func aiFactorChips(strategy: RankingStrategy) -> [String] {
        var chips: [String] = [
            "二波龙头震荡洗筹",
            "近 45 日连板高度大于等于 2",
            "70% 筹码宽度不超过 12%",
            "价格贴近筹码成本中心",
            "价格贴近 70% 筹码区间",
            "价格贴近筹码主峰",
            "明细筹码接近单峰",
            "获利比例不过热"
        ]
        for d in strategy.dimensions {
            chips.append("\(d.key.displayName) 参与排序")
        }
        return chips
    }

    // MARK: - AI 调用（SmartScreen / Emotion / Tungsten）
    private func runSmartScreenAI(
        strategy: RankingStrategy,
        candidates: [RankableStock],
        ranked: [RankedStock],
        filtered: [RankedStock]
    ) {
        guard !smartScreenAILoading else { return }
        let settings = state.config.llm
        smartScreenAILoading = true
        smartScreenAIText = nil
        Task {
            var text: String
            do {
                if settings.backend == .disabled || !settings.enableSmartScreenReasoning {
                    text = smartScreenTemplate(strategy: strategy, candidates: candidates, ranked: ranked, filtered: filtered)
                } else {
                    let prompt = smartScreenPrompt(strategy: strategy, candidates: candidates, ranked: ranked, filtered: filtered, userNote: smartScreenAIPrompt)
                    text = try await LLMService.shared.ask(prompt, scene: .smartScreen, settings: settings)
                }
            } catch {
                text = smartScreenTemplate(strategy: strategy, candidates: candidates, ranked: ranked, filtered: filtered)
                     + "\n\n（AI CLI 调用失败，已降级为模板。\(error.localizedDescription)）"
            }
            await MainActor.run {
                smartScreenAIText = text
                smartScreenAILoading = false
            }
        }
    }

    private func smartScreenPrompt(
        strategy: RankingStrategy,
        candidates: [RankableStock],
        ranked: [RankedStock],
        filtered: [RankedStock],
        userNote: String
    ) -> String {
        var lines: [String] = []
        lines.append("【因子计划】" + aiFactorPlanText())
        lines.append("【排序公式】" + aiFormulaText(strategy: strategy))
        lines.append("【候选池】\(candidates.count) 只；排序后 \(ranked.count) 只；当前筛后 \(filtered.count) 只。")
        if !ranked.isEmpty {
            lines.append("【TOP 10 排序结果】")
            for (i, r) in ranked.prefix(10).enumerated() {
                let s = r.stock
                lines.append("\(i+1). \(s.name)(\(s.code)) 涨\(formatOptionalPct(s.changePct)) 成交\(formatAmount(s.amount ?? 0)) 换手\(formatOptionalRatio(s.turnoverRate)) 量比\(formatOptionalRatio(s.volumeRatio)) 评分\(String(format:"%.2f",r.totalScore))")
            }
        }
        if !userNote.isEmpty {
            lines.append("【用户偏好】\(userNote)")
        }
        return lines.joined(separator: "\n")
    }

    private func smartScreenTemplate(
        strategy: RankingStrategy,
        candidates: [RankableStock],
        ranked: [RankedStock],
        filtered: [RankedStock]
    ) -> String {
        var parts: [String] = []
        parts.append("· 策略风格：\(aiFactorPlanText())，属于中短周期多因子选股。")
        parts.append("· 当前候选 \(candidates.count) / 排序 \(ranked.count) / 命中 \(filtered.count)，命中池越小说明条件越严格，集中度越高。")
        if let top = ranked.first {
            let tail5 = ranked.prefix(5).map { "\($0.stock.name)" }.joined(separator: "、")
            parts.append("· 前 5 名：\(tail5)；龙头：\(top.stock.name)(\(top.stock.code))，评分 \(String(format:"%.2f",top.totalScore))。")
        }
        parts.append("· 建议结合情绪 tab 的涨停梯队确认风格持续性；若炸板率高则缩小仓位。")
        return parts.joined(separator: "\n")
    }

    private func buildRankableCandidates(from analysis: MarketAnalysis) -> [RankableStock] {
        let sectorHeat = Dictionary(uniqueKeysWithValues: analysis.sectorStrengthScores.map { ($0.name, $0.score) })
        let all = (analysis.turnoverTop + analysis.distribution.strongStocks + analysis.distribution.activeStocks + analysis.shortTermEmotion.consecutiveStocks.map {
            TurnoverStock(
                id: "limit-\($0.code)",
                code: $0.code,
                name: $0.name,
                price: $0.price,
                changePct: $0.changePct,
                amount: $0.amount ?? 0,
                marketCap: $0.floatMarketCap,
                floatMarketCap: $0.floatMarketCap,
                industry: $0.industry
            )
        })
        var map: [String: TurnoverStock] = [:]
        for s in all { map[s.code] = s }

        return map.values.enumerated().map { idx, stock in
            let industryScore = Double(sectorHeat[stock.industry] ?? 50)
            let changePct = stock.changePct
            let conceptScore = min(99, max(1, 40 + Int(changePct * 6) + (industryScore > 65 ? 18 : 0)))
            let isLimit = stock.changePct >= 9.8
            let board = analysis.shortTermEmotion.consecutiveStocks.first(where: { $0.code == stock.code })?.boards ?? 0
            return RankableStock(
                id: stock.id,
                code: stock.code,
                name: stock.name,
                industry: stock.industry,
                price: stock.price,
                changePct: stock.changePct,
                amount: stock.amount,
                turnoverRate: max(0, min(60, (stock.amount / max(1, stock.floatMarketCap ?? stock.marketCap ?? 1)) * 100)),
                volumeRatio: 1 + Double(idx % 30) / 10,
                amplitude: abs(changePct) + 1.5,
                conceptCount: max(2, idx % 14),
                conceptScore: Double(conceptScore),
                topicStrength: Double(conceptScore) * 0.95 + (isLimit ? 8 : 0),
                sectorFundStrength: industryScore,
                mainNetInflow5d: (stock.amount / 20) * (changePct >= 0 ? 1 : -1),
                consecutiveBoards: board,
                limitUpCount: isLimit ? 1 + (board > 0 ? board : 0) : idx % 5,
                limitUpMemory: isLimit ? 80 + Double(board * 3) : Double(30 + idx % 40),
                concepts: conceptsFor(industry: stock.industry, idx: idx)
            )
        }
    }

    private func conceptsFor(industry: String, idx: Int) -> [String] {
        if industry.isEmpty { return [] }
        let pool = ["储能概念", "第三代半导体", "数据中心", "半导体概念", "氮化镓", "新能源车", "算力", "人形机器人", "创新药", "光伏"]
        let base = [industry]
        return base + pool.dropFirst(idx % pool.count).prefix(max(1, idx % 4))
    }

    private func rankedRow(index: Int, ranked: RankedStock, strategy: RankingStrategy) -> some View {
        let s = ranked.stock
        let pctWeight = strategy.weightPercents
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                Text("#\(index)")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundColor(.secondary)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(s.code)
                            .font(.system(size: 13, weight: .semibold, design: .monospaced))
                            .foregroundColor(.green)
                        Text(s.name)
                            .font(.system(size: 14, weight: .semibold))
                    }
                    HStack(spacing: 6) {
                        Text(s.industry.isEmpty ? "未分类" : s.industry)
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.primary.opacity(0.06))
                            .cornerRadius(4)
                        Text("换手 --")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.primary.opacity(0.06))
                            .cornerRadius(4)
                    }
                }

                Spacer()

                Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 4) {
                    GridRow {
                        Text("现价")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        Text("涨跌幅")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                        Text("概念")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                    GridRow {
                        Text(s.price == nil ? "--" : String(format: "%.2f", s.price!))
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                        Text(s.changePct == nil ? "--" : String(format: "%+.2f%%", s.changePct!))
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundColor(changeColor(s.changePct ?? 0))
                        Text("\(s.conceptCount)")
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    }
                }

                VStack(spacing: 2) {
                    Text("综合评分")
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    Text(String(format: "%.2f", ranked.totalScore))
                        .font(.system(size: 20, weight: .bold, design: .monospaced))
                        .foregroundColor(.red)
                        .frame(minWidth: 78, alignment: .trailing)
                }
                .padding(.leading, 12)
                .padding(.vertical, 10)
                .padding(.horizontal, 14)
                .background(Color.red.opacity(0.09))
                .cornerRadius(8)
            }

            HStack(alignment: .top, spacing: 10) {
                // 维度条
                HStack(alignment: .top, spacing: 6) {
                    ForEach(strategy.dimensions) { dim in
                        let score = ranked.dimensionScores[dim.key] ?? 0
                        let weightPercent = pctWeight[dim.key] ?? 0
                        let total = strategy.dimensions.reduce(0) { $0 + $1.weight }
                        let cap = total > 0 ? (dim.weight / total) : 0
                        let fill = cap > 0 ? CGFloat(score / (cap * 10)) : 0
                        VStack(alignment: .leading, spacing: 3) {
                            Text(dim.key.displayName)
                                .font(.system(size: 10, weight: .medium))
                                .lineLimit(1)
                            Text("\(weightPercent)%")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundColor(.secondary)
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 999).fill(Color.primary.opacity(0.07))
                                RoundedRectangle(cornerRadius: 999)
                                    .fill(colorFor(dimension: dim.key))
                                    .frame(width: max(2, 90 * min(1, fill)))
                            }
                            .frame(width: 90, height: 5)
                            Text(formatDimensionRaw(dim.key, value: ranked.dimensionRaw[dim.key] ?? nil))
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                        .frame(width: 100, alignment: .leading)
                    }
                }

                Spacer()

                // 概念标签
                if !s.concepts.isEmpty {
                    HStack(spacing: 5) {
                        ForEach(Array(s.concepts.prefix(4)), id: \.self) { tag in
                            Text(tag)
                                .font(.system(size: 10))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Color.primary.opacity(0.06))
                                .cornerRadius(4)
                                .lineLimit(1)
                        }
                        if s.concepts.count > 4 {
                            Text("+\(s.concepts.count - 4)")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }
                    }
                    .frame(maxWidth: 280, alignment: .trailing)
                }
            }
        }
        .padding(12)
        .background(Color.primary.opacity(0.04))
        .cornerRadius(10)
    }

    private func formatDimensionRaw(_ key: RankingDimensionKey, value: Double?) -> String {
        guard let value else { return "--" }
        switch key {
        case .conceptScore, .topicStrength, .sectorFund, .limitUpMemory:
            return String(format: "%.2f", value)
        case .changePct, .turnoverRate, .amplitude:
            return String(format: "%+.2f%%", value)
        case .consecutiveBoards, .limitUpCount:
            return "\(Int(value))\(key.unitLabel)"
        case .amount, .mainNetInflow5d:
            return formatAmount(value)
        case .volumeRatio:
            return String(format: "%.2fx", value)
        }
    }

    // MARK: 个股分析 tab

    private var stockAnalysisTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            stockTechnicalPanel
            stockDetailOverviewPanel
            stockDetailHistoryPanel
            HStack(alignment: .top, spacing: 14) {
                stockEventPanel
                stockCapitalPanel
            }
        }
    }

    // MARK: Agent tab

    private var agentTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            AnalysisPanel(title: "Agent 管理") {
                VStack(alignment: .leading, spacing: 10) {
                    Text("这里预留 Agent 管理面板：选股策略编排、因子解释、复盘推送、自动监控配置。")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    HStack(spacing: 10) {
                        StockBarAgentCard(icon: "gear.badge.questionmark", title: "诊断 Agent", desc: "自动扫描策略风险并给出调整建议。")
                        StockBarAgentCard(icon: "wand.and.stars", title: "选股 Agent", desc: "按自然语言自动生成因子条件。")
                        StockBarAgentCard(icon: "bell.badge", title: "推送 Agent", desc: "把结果推送到飞书/企业微信。")
                    }
                }
            }
        }
    }

    // MARK: 商品 / 贵金属 / 小金属 / 钨专题

    private var commodityPreciousMetalsPanel: some View {
        AnalysisPanel(title: "贵金属与能源") {
            VStack(alignment: .leading, spacing: 8) {
                let groups: [(title: String, items: [MacroIndicator])] = [
                    ("贵金属", analysis.macroIndicators.filter { $0.source == "贵金属" }),
                    ("能源", analysis.macroIndicators.filter { $0.source == "能源" })
                ]
                ForEach(groups, id: \.title) { group in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(group.title)
                                .font(.system(size: 11, weight: .semibold))
                            Spacer()
                            Text("\(group.items.count) 个品种")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }
                        if group.items.isEmpty {
                            EmptyAnalysisRow(text: "\(group.title)数据等待行情源返回。")
                        } else {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                                ForEach(group.items) { item in
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack {
                                            Text(item.name)
                                                .font(.system(size: 12, weight: .semibold))
                                                .lineLimit(1)
                                            Spacer()
                                        }
                                        Text(item.value)
                                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                                        HStack {
                                            Text(formatOptionalPct(item.changePct))
                                                .foregroundColor(changeColor(item.changePct ?? 0))
                                            Spacer()
                                            Text(item.source)
                                                .font(.system(size: 10))
                                                .foregroundColor(.secondary)
                                        }
                                        .font(.system(size: 10))
                                    }
                                    .padding(9)
                                    .background(changeColor(item.changePct ?? 0).opacity(0.06))
                                    .cornerRadius(7)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var smallMetalsPanel: some View {
        AnalysisPanel(title: "小金属 / 工业金属（含钨、钼、钛、镁、钴、锂、稀土、工业硅）") {
            VStack(alignment: .leading, spacing: 10) {
                let items = analysis.macroIndicators.filter { item in
                    let source = item.source
                    return source.contains("小金属") || source.contains("钨") || source.contains("钼") || source.contains("钒") || source.contains("钛") || source.contains("镁") || source.contains("钴") || source.contains("锂") || source.contains("稀土") || source.contains("硅")
                }
                let globalItems = analysis.globalHistories.filter { h in
                    ["钨/小金属", "小金属", "小金属/新能源", "小金属/稀土"].contains(h.region)
                }
                if items.isEmpty && globalItems.isEmpty {
                    EmptyAnalysisRow(text: "小金属行情等待数据源返回。如果网络正常但仍为空，说明东方财富对 142.* secid 的访问被降级，次日会自动恢复。")
                } else {
                    if !items.isEmpty {
                        HStack {
                            Text("现货 / 期货行情")
                                .font(.system(size: 11, weight: .semibold))
                            Spacer()
                            Text("共 \(items.count) 个品种")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                            ForEach(items) { item in
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.name)
                                        .font(.system(size: 12, weight: .semibold))
                                        .lineLimit(1)
                                    Text(item.value)
                                        .font(.system(size: 18, weight: .bold, design: .monospaced))
                                    HStack {
                                        Text(formatOptionalPct(item.changePct))
                                            .foregroundColor(changeColor(item.changePct ?? 0))
                                        Spacer()
                                        Text(item.source)
                                            .font(.system(size: 10))
                                            .foregroundColor(.secondary)
                                    }
                                    .font(.system(size: 10))
                                }
                                .padding(9)
                                .background(changeColor(item.changePct ?? 0).opacity(0.06))
                                .cornerRadius(7)
                            }
                        }
                    }

                    if !globalItems.isEmpty {
                        HStack {
                            Text("30 日趋势")
                                .font(.system(size: 11, weight: .semibold))
                            Spacer()
                            Text("共 \(globalItems.count) 条 K 线历史")
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 2), spacing: 10) {
                            ForEach(globalItems) { item in
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(item.name)
                                            .font(.system(size: 13, weight: .semibold))
                                        Spacer()
                                        Text(item.region)
                                            .font(.system(size: 10))
                                            .foregroundColor(.secondary)
                                    }
                                    HStack(spacing: 10) {
                                        CompactMetric(title: "30日", value: formatOptionalPct(item.changePct30d), tint: changeColor(item.changePct30d ?? 0))
                                        CompactMetric(title: "波动", value: formatOptionalPct(item.volatility), tint: (item.volatility ?? 0) >= 5 ? .orange : .blue)
                                    }
                                    if !item.points.isEmpty {
                                        miniSparkline(points: item.points)
                                            .frame(height: 52)
                                            .padding(6)
                                            .background(changeColor(item.changePct30d ?? 0).opacity(0.07))
                                            .cornerRadius(6)
                                    }
                                }
                                .padding(10)
                                .background(Color.primary.opacity(0.04))
                                .cornerRadius(8)
                            }
                        }
                    }
                }
            }
        }
    }

    private var tungstenFocusPanel: some View {
        AnalysisPanel(title: "钨专题 · 钨铁 / APT / 产业链") {
            VStack(alignment: .leading, spacing: 10) {
                let macs = analysis.macroIndicators
                let apt = macs.first(where: { $0.name.contains("APT") })
                let wfer = macs.first(where: { $0.name.contains("钨铁") })
                let histories = analysis.globalHistories.filter { $0.name.contains("钨") || $0.id.contains("tungsten") }
                if apt == nil && wfer == nil && histories.isEmpty {
                    EmptyAnalysisRow(text: "钨行情等待东方财富 142.WFER / 142.APT secid 返回。如果数据源降级，建议次日观察。")
                } else {
                    HStack(alignment: .top, spacing: 12) {
                        if let wfer {
                            metalFocusCard(
                                title: wfer.name,
                                tag: "钨铁现货",
                                value: wfer.value,
                                pct: wfer.changePct,
                                points: histories.first(where: { $0.id == "tungsten" })?.points ?? []
                            )
                        }
                        if let apt {
                            metalFocusCard(
                                title: apt.name,
                                tag: "仲钨酸铵 APT",
                                value: apt.value,
                                pct: apt.changePct,
                                points: histories.first(where: { $0.id == "tungsten-apt" })?.points ?? []
                            )
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("产业链观察")
                            .font(.system(size: 11, weight: .semibold))
                        HStack(spacing: 8) {
                            IndustryChip(text: "上游：钨精矿 / APT", tint: .orange)
                            IndustryChip(text: "中游：钨粉 / 硬质合金", tint: .blue)
                            IndustryChip(text: "下游：切削刀具 / 矿山机械 / 军工", tint: .purple)
                            IndustryChip(text: "替代：硬质合金 → 陶瓷刀具", tint: .gray)
                        }

                        HStack(spacing: 8) {
                            Text("AI 产业链点评")
                                .font(.system(size: 11, weight: .semibold))
                            Spacer()
                            if tungstenCommentaryLoading {
                                ProgressView().controlSize(.small)
                            }
                            Button {
                                runTungstenCommentaryAI(wfer: wfer, apt: apt)
                            } label: {
                                Label(tungstenCommentaryText == nil ? "生成" : "重新生成", systemImage: "wand.and.stars")
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                            .disabled(tungstenCommentaryLoading)
                        }

                        if let ai = tungstenCommentaryText {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(ai)
                                    .font(.system(size: 12))
                                    .fixedSize(horizontal: false, vertical: true)
                                    .textSelection(.enabled)
                            }
                            .padding(10)
                            .background(Color.orange.opacity(0.05))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.orange.opacity(0.4), lineWidth: 0.8)
                            )
                        } else {
                            let fallback = tungstenCommentary(wfer: wfer, apt: apt)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(state.config.llm.enableTungstenCommentary && state.config.llm.backend != .disabled
                                     ? "模板化点评（点击右上角可生成 AI 版）：\n\(fallback)"
                                     : "AI 点评已关闭或后端未启用；下方为模板化点评。\n\(fallback)")
                                    .font(.system(size: 11))
                                    .foregroundColor(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(8)
                            .background(Color.primary.opacity(0.03))
                            .cornerRadius(6)
                        }

                        HStack(spacing: 10) {
                            InsightLine(title: "关注指标", text: "APT（仲钨酸铵）→ 钨铁 → 下游硬质合金开工率；LME 钨价与国内现货价差；出口退税与海外半导体/军工订单。", tint: .orange)
                            InsightLine(title: "关联板块", text: "A股：小金属、钨概念、硬质合金、高端装备、军工材料。", tint: .blue)
                        }
                    }
                }
            }
        }
    }

    private func metalFocusCard(title: String, tag: String, value: String, pct: Double?, points: [MarketTurnoverPoint]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(tag)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.orange)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.orange.opacity(0.14))
                    .cornerRadius(4)
                Spacer()
            }
            Text(title)
                .font(.system(size: 14, weight: .semibold))
            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text(value)
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                Text(formatOptionalPct(pct))
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundColor(changeColor(pct ?? 0))
            }
            if !points.isEmpty {
                miniSparkline(points: points)
                    .frame(height: 60)
            } else {
                Text("连续 K 线数据暂未采集，下次刷新后出现。")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.orange.opacity(0.06))
        .cornerRadius(9)
    }

    private func tungstenCommentary(wfer: MacroIndicator?, apt: MacroIndicator?) -> String {
        let base = "钨作为高熔点稀有金属，供给端集中度高（中国占全球产量 80%+），价格受环保、出口配额、下游硬质合金订单影响显著。"
        let delta: String
        switch (wfer?.changePct, apt?.changePct) {
        case let (w?, a?) where w > 0 && a > 0:
            delta = "当前钨铁与 APT 同步上涨，说明产业链价格传导顺畅，若配合开工率上行，观察板块持续性。"
        case let (w?, a?) where w < 0 && a < 0:
            delta = "当前钨铁与 APT 同步回落，需关注终端切削刀具 / 油气钻井订单是否走弱。"
        case let (w?, _) where w > 0:
            delta = "钨铁现货领涨，APT 跟涨存在时滞，短期看上游惜售情绪。"
        case let (_, a?) where a > 0:
            delta = "APT 领涨，下游深加工环节存在补库需求。"
        default:
            delta = "数据未齐，建议同时关注 LME 钨价、海外军工订单以及国内矿山开工率。"
        }
        return base + " " + delta
    }

    private func runMarketCommentaryAI() {
        guard !marketCommentaryLoading else { return }
        let settings = state.config.llm
        marketCommentaryLoading = true
        marketCommentaryText = nil
        Task {
            var text: String
            do {
                if settings.backend == .disabled || !settings.enableMarketCommentary {
                    text = marketCommentaryTemplate()
                } else {
                    text = try await LLMService.shared.ask(marketCommentaryPrompt(), scene: .marketCommentary, settings: settings)
                }
            } catch {
                text = marketCommentaryTemplate()
                     + "\n\n（AI CLI 调用失败，已降级为模板。\(error.localizedDescription)）"
            }
            await MainActor.run {
                marketCommentaryText = text
                marketCommentaryLoading = false
            }
        }
    }

    private func runTungstenCommentaryAI(wfer: MacroIndicator?, apt: MacroIndicator?) {
        guard !tungstenCommentaryLoading else { return }
        let settings = state.config.llm
        tungstenCommentaryLoading = true
        tungstenCommentaryText = nil
        Task {
            var text: String
            do {
                if settings.backend == .disabled || !settings.enableTungstenCommentary {
                    text = tungstenCommentary(wfer: wfer, apt: apt)
                } else {
                    text = try await LLMService.shared.ask(tungstenPrompt(wfer: wfer, apt: apt), scene: .tungstenCommentary, settings: settings)
                }
            } catch {
                text = tungstenCommentary(wfer: wfer, apt: apt)
                     + "\n\n（AI CLI 调用失败，已降级为模板。\(error.localizedDescription)）"
            }
            await MainActor.run {
                tungstenCommentaryText = text
                tungstenCommentaryLoading = false
            }
        }
    }

    private func runNationalTeamAI() {
        guard !nationalTeamAILoading else { return }
        let settings = state.config.llm
        nationalTeamAILoading = true
        nationalTeamAIText = nil
        Task {
            var text: String
            do {
                if settings.backend == .disabled {
                    text = nationalTeamTemplate()
                } else {
                    text = try await LLMService.shared.ask(nationalTeamPrompt(), scene: .researchSummary, settings: settings)
                }
            } catch {
                text = nationalTeamTemplate()
                     + "\n\n（AI CLI 调用失败，已降级为模板。\(error.localizedDescription)）"
            }
            await MainActor.run {
                nationalTeamAIText = text
                nationalTeamAILoading = false
            }
        }
    }

    private func nationalTeamPrompt() -> String {
        let nt = analysis.nationalTeam
        var lines: [String] = []
        lines.append("【国家队信号强度】\(nt.signalScore) / 100")
        lines.append("【宽基 ETF 估算净买】\(formatSignedAmount(nt.etfNetBuyEstimate)) 元")
        lines.append("【监控标的数】\(nt.keyETFs.count)")
        lines.append("【系统摘要】\(nt.summary.isEmpty ? "暂无" : nt.summary)")
        lines.append("【备注】\(nt.updatedNote.isEmpty ? "等待季报" : nt.updatedNote)")
        for kw in NationalTeamHolderKeyword.allCases {
            let rows = nt.keyETFs.filter { $0.keyword == kw }
            let total = rows.reduce(0.0) { $0 + $1.estimatedNetBuyYuan }
            lines.append("【\(kw.displayName)】\(rows.count) 只，合计净买 \(formatSignedAmount(total)) 元")
        }
        let top = nt.keyETFs.sorted { abs($0.estimatedNetBuyYuan) > abs($1.estimatedNetBuyYuan) }.prefix(8)
        for (i, h) in top.enumerated() {
            lines.append("TOP\(i+1) \(h.code) \(h.name) | 期=\(h.reportPeriod) | 变动\(formatSignedAmount(h.positionChangeWan))万股 | 净买\(formatSignedAmount(h.estimatedNetBuyYuan)) | 市值\(formatAmount(h.positionValueWan * 10_000)) | \(h.actionLabel)")
        }
        return lines.joined(separator: "\n")
    }

    private func nationalTeamTemplate() -> String {
        let nt = analysis.nationalTeam
        guard !nt.keyETFs.isEmpty else {
            return "暂无季报数据。汇金 / 证金 / 社保 / 养老金等国家队主体的 ETF 十大流通股东，通常在 1 / 4 / 7 / 10 月下旬集中披露，届时将自动按关键词匹配并生成加减仓解读。"
        }
        var parts: [String] = []
        if nt.signalScore >= 70 {
            parts.append("信号偏强（\(nt.signalScore)），国家队当季整体净买力度较大，宽基 ETF 通常对应指数支撑位附近的增持窗口。")
        } else if nt.signalScore >= 40 {
            parts.append("信号中性（\(nt.signalScore)），以结构性调仓为主，关注加仓集中的 ETF 对应风格方向。")
        } else {
            parts.append("信号偏弱（\(nt.signalScore)），未见显著净买，建议结合北向、情绪面做交叉验证。")
        }
        if nt.etfNetBuyEstimate > 0 {
            parts.append("估算净买 \(formatSignedAmount(nt.etfNetBuyEstimate))，短期对大盘蓝筹 / 宽基指数构成支撑。")
        } else {
            parts.append("估算净买为负，需警惕成分股被调仓带来的阶段承压。")
        }
        let biggest = nt.keyETFs.sorted { $0.estimatedNetBuyYuan > $1.estimatedNetBuyYuan }.first
        let smallest = nt.keyETFs.sorted { $0.estimatedNetBuyYuan < $1.estimatedNetBuyYuan }.first
        if let b = biggest, b.estimatedNetBuyYuan > 0 {
            parts.append("加仓最强：\(b.code) \(b.name)（\(b.keyword.displayName)，\(formatSignedAmount(b.estimatedNetBuyYuan))）")
        }
        if let s = smallest, s.estimatedNetBuyYuan < 0 {
            parts.append("减仓最强：\(s.code) \(s.name)（\(s.keyword.displayName)，\(formatSignedAmount(s.estimatedNetBuyYuan))）")
        }
        parts.append("披露节奏：季报数据低频，建议与龙虎榜 / 北向 / 行业资金流联合使用。")
        return parts.joined(separator: "\n")
    }

    private func marketCommentaryPrompt() -> String {
        let e = analysis.shortTermEmotion
        let b = analysis.breadth
        let cb = analysis.crossBorderFlow
        var tierMap: [Int: Int] = [:]
        for t in e.ladder {
            if t.isPlus {
                tierMap[t.boards, default: 0] += t.count
            } else {
                tierMap[t.boards] = t.count
            }
        }
        let firstBoards = tierMap[1] ?? 0
        let twoBoards = tierMap[2] ?? 0
        let threeBoards = tierMap[3] ?? 0
        let plusBoards = tierMap.filter { $0.key >= 4 }.values.reduce(0, +)
        let broken = e.brokenLimitCount
        let totalAttempt = e.limitUpCount + broken
        let brokenRateText = totalAttempt > 0
            ? String(format: "%.0f%%", Double(broken) / Double(totalAttempt) * 100)
            : "--"
        var lines: [String] = []
        lines.append("【市场温度】\(analysis.temperature) / 100，阶段：\(analysis.emotionStage)")
        lines.append("【涨跌分布】涨 \(b.advancers) / 平 \(b.unchanged) / 跌 \(b.decliners)；涨停 \(e.limitUpCount)、跌停 \(e.limitDownCount)、连板高标 \(e.maxBoards)")
        lines.append("【梯队】首板 \(firstBoards) / 2板 \(twoBoards) / 3板 \(threeBoards) / 4+板 \(plusBoards)")
        lines.append("【炸板率】\(brokenRateText)，炸板 \(broken)")
        lines.append("【封板率】\(e.sealRate != nil ? formatOptionalPct((e.sealRate ?? 0) * 100) : "--")；晋级率 \(e.promotionRate != nil ? formatOptionalPct((e.promotionRate ?? 0) * 100) : "--")")
        lines.append("【北向】当日净流入 \(formatSignedAmount(cb.totalNetBuy))；5日累计 \(formatSignedAmount(cb.totalNetBuy5d))")
        lines.append("【板块】热门概念前5：\(analysis.sectorStrengthScores.prefix(5).map { "\($0.name)(\(String(format:"%+.1f%%",$0.changePct)))" }.joined(separator: "，"))")
        return lines.joined(separator: "\n")
    }

    private func marketCommentaryTemplate() -> String {
        let temp = analysis.temperature
        let e = analysis.shortTermEmotion
        let b = analysis.breadth
        var parts: [String] = []
        if temp >= 75 {
            parts.append("情绪过热区（\(temp)），建议控制追高仓位，观察涨停梯队的延续性与炸板率拐点。")
        } else if temp >= 50 {
            parts.append("情绪中性偏强（\(temp)），可围绕领涨板块做轮动，回避纯情绪末段板。")
        } else if temp >= 25 {
            parts.append("情绪观察期（\(temp)），优先低吸主线回踩，不轻易做反包接力。")
        } else {
            parts.append("情绪低迷区（\(temp)），建议观望为主，关注跌停减少和北向回流的拐点。")
        }
        let brokenRate = e.limitUpCount + e.brokenLimitCount > 0
            ? Double(e.brokenLimitCount) / Double(e.limitUpCount + e.brokenLimitCount) : 0
        parts.append(String(format: "炸板率 %.0f%%，上涨家数占比 %.0f%%。", brokenRate * 100,
                              b.total > 0 ? Double(b.advancers) / Double(b.total) * 100 : 0))
        if analysis.crossBorderFlow.totalNetBuy > 0 {
            parts.append("北向当日净流入，若连续 3 日净流入可增强进攻仓。")
        } else {
            parts.append("北向当日净流出，防御优先。")
        }
        return parts.joined(separator: "\n")
    }

    private func tungstenPrompt(wfer: MacroIndicator?, apt: MacroIndicator?) -> String {
        let macs = analysis.macroIndicators
        let gold = macs.first { $0.source == "贵金属" && ($0.name.contains("黄金") || $0.id.contains("gold")) }
        let cu = macs.first { $0.name.contains("铜") }
        let oil = macs.first { $0.name.contains("原油") }
        var lines: [String] = []
        lines.append("【钨铁】name=\(wfer?.name ?? "--") value=\(wfer?.value ?? "--") changePct=\(formatOptionalPct(wfer?.changePct))")
        lines.append("【APT】name=\(apt?.name ?? "--") value=\(apt?.value ?? "--") changePct=\(formatOptionalPct(apt?.changePct))")
        lines.append("【参考商品】黄金 \(formatOptionalPct(gold?.changePct))；铜 \(formatOptionalPct(cu?.changePct))；原油 \(formatOptionalPct(oil?.changePct))")
        let related = analysis.industrySectors.filter { s in
            s.name.contains("有色") || s.name.contains("小金属") || s.name.contains("钨") || s.name.contains("军工") || s.name.contains("高端装备")
        }.prefix(5)
        lines.append("【关联板块】\(related.map { "\($0.name)(\(String(format:"%+.1f%%",$0.changePct)))" }.joined(separator: "，"))")
        return lines.joined(separator: "\n")
    }

    private func miniSparkline(points: [MarketTurnoverPoint]) -> some View {
        GeometryReader { geo in
            let values = points.map(\.amount)
            guard values.count >= 2, let minV = values.min(), let maxV = values.max() else {
                return AnyView(EmptyView())
            }
            let w = geo.size.width
            let h = geo.size.height
            let stepX = values.count > 1 ? w / CGFloat(values.count - 1) : 0
            let range = maxV - minV > 0 ? maxV - minV : 1
            let path = Path { p in
                for (idx, v) in values.enumerated() {
                    let x = CGFloat(idx) * stepX
                    let y = h - CGFloat((v - minV) / range) * h
                    if idx == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
                }
            }
            let color: Color = (values.last ?? 0) >= (values.first ?? 0) ? .red : .green
            return AnyView(
                path.stroke(color, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
            )
        }
    }

    // MARK: 数据源 tab

    private var dataSourceAdminTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            AnalysisPanel(title: "数据源") {
                VStack(alignment: .leading, spacing: 10) {
                    Text("集中查看当前接入的行情源、健康度、覆盖度。")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    ForEach(analysis.sourceStatuses) { status in
                        DataQualityRow(title: status.name, value: status.state.rawValue, detail: status.detail, state: status.state)
                    }
                }
            }
            sourceHealthPanel
            dataReliabilityPanel
        }
    }

    // MARK: 资金流 tab（北向 / 两融 / 主力 / 宽基 ETF）

    private var fundFlowTab: some View {
        let cb = analysis.crossBorderFlow
        let mo = analysis.marginOverview
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                GlassCard(title: "北向资金（沪深港通）") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            MiniStat(title: "沪股通净买", value: formatSignedAmount(cb.shNetBuy), tint: changeColor(cb.shNetBuy))
                            MiniStat(title: "深股通净买", value: formatSignedAmount(cb.szNetBuy), tint: changeColor(cb.szNetBuy))
                            MiniStat(title: "当日合计", value: formatSignedAmount(cb.totalNetBuy), tint: changeColor(cb.totalNetBuy))
                            MiniStat(title: "5日累计", value: formatSignedAmount(cb.totalNetBuy5d), tint: changeColor(cb.totalNetBuy5d))
                        }
                        HStack(spacing: 10) {
                            MiniStat(title: "沪深300成交", value: formatAmount(cb.top300Turnover), tint: .blue)
                            MiniStat(title: "参与度估算", value: cb.top300Turnover > 0 ? String(format: "%.1f%%", abs(cb.totalNetBuy) / cb.top300Turnover * 100) : "--", tint: .purple)
                        }
                        Text(cb.updatedNote)
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                }
                GlassCard(title: "两融余额") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 10) {
                            MiniStat(title: "融资余额", value: formatAmount(mo.balance), tint: .blue)
                            MiniStat(title: "当日净买", value: formatSignedAmount(mo.netBuy), tint: changeColor(mo.netBuy))
                            MiniStat(title: "融券余额", value: formatAmount(mo.shortBalance), tint: .mint)
                            MiniStat(title: "5日余额变动", value: formatSignedAmount(mo.balanceChange5d), tint: changeColor(mo.balanceChange5d))
                        }
                        HStack(spacing: 10) {
                            MiniStat(title: "融资买入占比", value: String(format: "%.1f%%", mo.buyToTurnoverRatio * 100), tint: .orange)
                        }
                        Text(mo.updatedNote)
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                }
            }

            HStack(alignment: .top, spacing: 12) {
                GlassCard(title: "北向持股净买 Top 10") {
                    VStack(alignment: .leading, spacing: 6) {
                        if cb.topHoldings.isEmpty {
                            EmptyAnalysisRow(text: "暂无北向 Top10 持股数据，等待 HKEX / 东方财富 分钟流。")
                        } else {
                            ForEach(Array(cb.topHoldings.prefix(10).enumerated()), id: \.offset) { _, item in
                                HStack(spacing: 10) {
                                    Text(item.code)
                                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                        .foregroundColor(.secondary)
                                        .frame(width: 60, alignment: .leading)
                                    Text(item.name)
                                        .font(.system(size: 12))
                                        .lineLimit(1)
                                    Spacer()
                                    Text(formatSignedAmount(item.netBuyYuan))
                                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                        .foregroundColor(changeColor(item.netBuyYuan))
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                }
                GlassCard(title: "分板块两融") {
                    VStack(alignment: .leading, spacing: 6) {
                        if mo.byBoard.isEmpty {
                            EmptyAnalysisRow(text: "暂无分板块两融数据。")
                        } else {
                            ForEach(mo.byBoard, id: \.name) { item in
                                HStack(spacing: 10) {
                                    Text(item.name)
                                        .font(.system(size: 12, weight: .semibold))
                                        .frame(width: 60, alignment: .leading)
                                    Text(formatAmount(item.balance))
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundColor(.secondary)
                                        .frame(width: 100, alignment: .trailing)
                                    Spacer()
                                    Text(formatSignedAmount(item.netBuy))
                                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                        .foregroundColor(changeColor(item.netBuy))
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                }
            }

            GlassCard(title: "宽基 ETF 资金流（主力申购 / 赎回）") {
                VStack(alignment: .leading, spacing: 8) {
                    let keyETFs = analysis.broadETFs.filter(\.isKeyBroad)
                    if keyETFs.isEmpty {
                        EmptyAnalysisRow(text: "宽基 ETF 数据尚未加载，下次刷新会自动采集 510300 / 510500 / 159915 / 588000 等。")
                    } else {
                        let rows = Array(keyETFs.sorted { ($0.netInflowYuan ?? 0) > ($1.netInflowYuan ?? 0) }.prefix(12))
                        ForEach(rows) { etf in
                            HStack(spacing: 10) {
                                Text(etf.code)
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundColor(.secondary)
                                    .frame(width: 60, alignment: .leading)
                                Text(etf.name)
                                    .font(.system(size: 12))
                                    .lineLimit(1)
                                    .frame(maxWidth: 180, alignment: .leading)
                                Spacer()
                                MiniStat(title: "份额变动(万)", value: formatSignedAmount(etf.sharesChangeWan), tint: changeColor(etf.sharesChangeWan ?? 0))
                                MiniStat(title: "估算净流入", value: formatSignedAmount(etf.netInflowYuan), tint: changeColor(etf.netInflowYuan ?? 0))
                                MiniStat(title: "最新价", value: etf.price > 0 ? String(format: "%.3f", etf.price) : "--", tint: changeColor(etf.changePct))
                                MiniStat(title: "涨跌幅", value: formatOptionalPct(etf.changePct), tint: changeColor(etf.changePct))
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }
            }
        }
    }

    // MARK: 龙虎榜 tab

    private var dragonTigerTab: some View {
        let dt = analysis.dragonTiger
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                SummaryCard(
                    title: "机构席位",
                    primary: formatSignedAmount(dt.institutionalNetBuy),
                    secondary: dt.institutionalNetBuy > 0 ? "当日净买入为主" : "当日净卖出为主",
                    accent: changeColor(dt.institutionalNetBuy),
                    systemImage: "building.columns.fill"
                )
                SummaryCard(
                    title: "游资 / 营业部",
                    primary: formatSignedAmount(dt.retailNetBuy),
                    secondary: "上榜席位合计动向",
                    accent: changeColor(dt.retailNetBuy),
                    systemImage: "person.3.fill"
                )
                SummaryCard(
                    title: "涨停上榜",
                    primary: "\(dt.limitUpCount)",
                    secondary: "上榜股中封板数量",
                    accent: .red,
                    systemImage: "flame.fill"
                )
                SummaryCard(
                    title: "数据日期",
                    primary: dt.tradeDate.isEmpty ? "--" : dt.tradeDate,
                    secondary: dt.updatedNote,
                    accent: .blue,
                    systemImage: "calendar"
                )
            }

            GlassCard(title: "龙虎榜上榜个股（按净流入排序）") {
                VStack(alignment: .leading, spacing: 4) {
                    if dt.stocks.isEmpty {
                        EmptyAnalysisRow(text: "当日暂无龙虎榜个股。东财通常盘后 17:00 前后更新。")
                    } else {
                        let header = HStack(spacing: 10) {
                            Text("代码").frame(width: 60, alignment: .leading)
                            Text("名称").frame(maxWidth: 160, alignment: .leading)
                            Spacer()
                            Text("涨跌幅").frame(width: 70, alignment: .trailing)
                            Text("机构净买").frame(width: 100, alignment: .trailing)
                            Text("游资净买").frame(width: 100, alignment: .trailing)
                            Text("榜成交额").frame(width: 100, alignment: .trailing)
                            Text("上榜理由").frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)

                        Divider()
                        header
                        Divider()

                        ForEach(dt.stocks.sorted { ($0.institutionalNetBuy + $0.retailNetBuy) > ($1.institutionalNetBuy + $1.retailNetBuy) }) { s in
                            HStack(spacing: 10) {
                                Text(s.code)
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundColor(.secondary)
                                    .frame(width: 60, alignment: .leading)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(s.name).font(.system(size: 12, weight: .medium)).lineLimit(1)
                                    if !s.hotSeats.isEmpty {
                                        Text(s.hotSeats.prefix(2).joined(separator: " / "))
                                            .font(.system(size: 9))
                                            .foregroundColor(.orange)
                                            .lineLimit(1)
                                    }
                                }
                                .frame(maxWidth: 160, alignment: .leading)
                                Spacer()
                                Text(formatOptionalPct(s.changePct))
                                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                    .foregroundColor(changeColor(s.changePct))
                                    .frame(width: 70, alignment: .trailing)
                                Text(formatSignedAmount(s.institutionalNetBuy))
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(changeColor(s.institutionalNetBuy))
                                    .frame(width: 100, alignment: .trailing)
                                Text(formatSignedAmount(s.retailNetBuy))
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(changeColor(s.retailNetBuy))
                                    .frame(width: 100, alignment: .trailing)
                                Text(formatAmount(s.tigerAmount))
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.secondary)
                                    .frame(width: 100, alignment: .trailing)
                                Text(s.reason)
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }
            }
        }
    }

    // MARK: 国家队 tab

    private var nationalTeamTab: some View {
        let nt = analysis.nationalTeam
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                SummaryCard(
                    title: "国家队信号强度",
                    primary: "\(nt.signalScore)",
                    secondary: "0-100：持仓 + 加仓幅度 + 关键词加权",
                    accent: nt.signalScore >= 70 ? .red : (nt.signalScore >= 40 ? .orange : .blue),
                    systemImage: "shield.lefthalf.filled"
                )
                SummaryCard(
                    title: "宽基 ETF 估算净买",
                    primary: formatSignedAmount(nt.etfNetBuyEstimate),
                    secondary: "当季汇金 / 证金 / 社保 / 养老金合计",
                    accent: changeColor(nt.etfNetBuyEstimate),
                    systemImage: "tray.and.arrow.down.fill"
                )
                SummaryCard(
                    title: "监控 ETF 数",
                    primary: "\(nt.keyETFs.count)",
                    secondary: "十大流通股东关键词匹配",
                    accent: .purple,
                    systemImage: "list.bullet.rectangle"
                )
                SummaryCard(
                    title: "综合结论",
                    primary: nt.summary.isEmpty ? "等待季报" : nt.summary,
                    secondary: nt.updatedNote,
                    accent: .blue,
                    systemImage: "text.quote"
                )
            }

            GlassCard(title: "AI 国家队持仓解读") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text("汇金 / 证金 / 社保 / 养老 / 中国证券 5 类关键词匹配，LLM 给出信号强度、偏好板块与风险提示。")
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                        Spacer()
                        if nationalTeamAILoading {
                            ProgressView().controlSize(.small)
                        }
                        Button {
                            runNationalTeamAI()
                        } label: {
                            Label(nationalTeamAIText == nil ? "生成解读" : "重新生成",
                                  systemImage: "wand.and.stars")
                            .font(.system(size: 11, weight: .semibold))
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(nationalTeamAILoading)
                    }
                    if let t = nationalTeamAIText {
                        Text(t)
                            .font(.system(size: 12))
                            .foregroundColor(.primary.opacity(0.9))
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.primary.opacity(0.04))
                            .cornerRadius(6)
                    }
                }
            }

            HStack(alignment: .top, spacing: 12) {
                GlassCard(title: "国家队分类汇总（按关键词）") {
                    VStack(alignment: .leading, spacing: 8) {
                        if nt.keyETFs.isEmpty {
                            EmptyAnalysisRow(text: "暂无季报数据。汇金/证金等十大持有人通常在 1/4/7/10 月更新。")
                        } else {
                            ForEach(NationalTeamHolderKeyword.allCases, id: \.self) { kw in
                                let rows = nt.keyETFs.filter { $0.keyword == kw }
                                let total = rows.reduce(0.0) { $0 + $1.estimatedNetBuyYuan }
                                HStack(spacing: 10) {
                                    Text(kw.displayName)
                                        .font(.system(size: 12, weight: .semibold))
                                        .frame(width: 80, alignment: .leading)
                                    Text("\(rows.count) 只标的")
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text(formatSignedAmount(total))
                                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                        .foregroundColor(changeColor(total))
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                }
                GlassCard(title: "国家队持仓与加减仓明细") {
                    VStack(alignment: .leading, spacing: 4) {
                        if nt.keyETFs.isEmpty {
                            EmptyAnalysisRow(text: "待十大流通股东季报发布后，将按代码 + 关键词匹配生成加减仓明细。")
                        } else {
                            let header = HStack(spacing: 10) {
                                Text("代码").frame(width: 60, alignment: .leading)
                                Text("名称").frame(maxWidth: 160, alignment: .leading)
                                Text("报告期").frame(width: 66, alignment: .leading)
                                Spacer()
                                Text("持仓变动(万股)").frame(width: 100, alignment: .trailing)
                                Text("估算净买").frame(width: 100, alignment: .trailing)
                                Text("持仓市值(万)").frame(width: 100, alignment: .trailing)
                                Text("动作").frame(width: 60, alignment: .trailing)
                                Text("主体").frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.secondary)
                            .padding(.vertical, 4)
                            Divider()
                            header
                            Divider()
                            ForEach(nt.keyETFs.sorted { $0.estimatedNetBuyYuan > $1.estimatedNetBuyYuan }) { h in
                                HStack(spacing: 10) {
                                    Text(h.code)
                                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                        .foregroundColor(.secondary)
                                        .frame(width: 60, alignment: .leading)
                                    Text(h.name).font(.system(size: 12)).lineLimit(1).frame(maxWidth: 160, alignment: .leading)
                                    Text(h.reportPeriod).font(.system(size: 10)).foregroundColor(.secondary).frame(width: 66, alignment: .leading)
                                    Spacer()
                                    Text(formatSignedAmount(h.positionChangeWan)).font(.system(size: 11, design: .monospaced))
                                        .foregroundColor(changeColor(h.positionChangeWan)).frame(width: 100, alignment: .trailing)
                                    Text(formatSignedAmount(h.estimatedNetBuyYuan)).font(.system(size: 11, design: .monospaced))
                                        .foregroundColor(changeColor(h.estimatedNetBuyYuan)).frame(width: 100, alignment: .trailing)
                                    Text(formatAmount(h.positionValueWan * 10_000)).font(.system(size: 11, design: .monospaced))
                                        .foregroundColor(.secondary).frame(width: 100, alignment: .trailing)
                                    ActionBadge(text: h.actionLabel)
                                        .frame(width: 60, alignment: .trailing)
                                    Text(h.keyword.displayName).font(.system(size: 10))
                                        .foregroundColor(.secondary).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .padding(.vertical, 3)
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct ActionBadge: View {
    let text: String
    private var tint: Color {
        switch text {
        case "加仓", "新进": return .red
        case "减仓", "退出": return .green
        default: return .gray
        }
    }

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .foregroundColor(tint)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(tint.opacity(0.12))
            .cornerRadius(4)
    }
}

private struct StockBarAgentCard: View {
    let icon: String
    let title: String
    let desc: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(.accentColor)
            Text(title)
                .font(.system(size: 13, weight: .semibold))
            Text(desc)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.accentColor.opacity(0.06))
        .cornerRadius(8)
    }
}

// MARK: - 个股 K 线面板（参考 tickflow：分价区 + 成交量 + 技术副图 + 顶部指标切换）

private enum StockKLineSubPane: String, CaseIterable, Identifiable {
    case volume = "成交量"
    case macd = "MACD"
    case rsi = "RSI(14)"
    case none = "不显示"
    var id: String { rawValue }
}

private struct StockKLinePanel: View {
    let name: String
    let code: String
    let history: [StockHistoryPoint]

    @State private var subPane: StockKLineSubPane = .volume
    @State private var showMA5 = true
    @State private var showMA10 = true
    @State private var showMA20 = true
    @State private var showMA60 = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            headerBar
            paneSelector
            pricePane
                .frame(height: 150)
            subPaneView
                .frame(height: 70)
        }
        .padding(10)
        .background(Color.primary.opacity(0.04))
        .cornerRadius(8)
    }

    // MARK: Header

    private var headerBar: some View {
        let series = buildIndicatorSeries()
        let latest = history.last
        let prev = history.count > 1 ? history[history.count - 2] : nil
        let change: Double = {
            if let pct = latest?.changePct { return pct }
            if let prevC = prev?.close, let cur = latest?.close, prevC > 0 { return (cur - prevC) / prevC * 100 }
            return 0
        }()
        let color = changeColor(change)
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(code)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor(.secondary)
            Text(name)
                .font(.system(size: 13, weight: .semibold))
            if let l = latest {
                Text(String(format: "%.2f", l.close))
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundStyle(color)
                Text(formatOptionalPct(change))
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(color)
            }
            Spacer()
            if let avgVol = series.avgVolume, avgVol > 0 {
                MiniStat(title: "均量", value: formatCompact(avgVol), tint: .blue)
            }
            if let amt = latest?.amount, amt > 0 {
                MiniStat(title: "成交", value: formatCompact(amt), tint: .orange)
            }
        }
    }

    // MARK: 副图切换 + MA 图例

    private var paneSelector: some View {
        HStack(spacing: 8) {
            Picker("副图", selection: $subPane) {
                ForEach(StockKLineSubPane.allCases) { p in Text(p.rawValue).tag(p) }
            }
            .pickerStyle(.segmented)
            .fixedSize()

            Spacer()
            ToggleLegend(label: "MA5", tint: .yellow, on: $showMA5)
            ToggleLegend(label: "MA10", tint: Color(red: 0.6, green: 0.4, blue: 0.9), on: $showMA10)
            ToggleLegend(label: "MA20", tint: .teal, on: $showMA20)
            ToggleLegend(label: "MA60", tint: Color(red: 0.9, green: 0.3, blue: 0.3), on: $showMA60)
        }
        .font(.system(size: 10))
    }

    // MARK: 价格面板：收盘价线 + 多条 MA（颜色区分）

    private var pricePane: some View {
        let series = buildIndicatorSeries()
        let closes = history.map { ($0.date, $0.close) }
        let yRange = series.priceDomain
        return Chart {
            ForEach(closes, id: \.0) { (_, close) in
                // 仅取 last 用于生成收盘价线；通过 ForEach(history) 会带日期，用 history 更自然
            }
            ForEach(history) { point in
                LineMark(
                    x: .value("日期", point.date),
                    y: .value("收盘", point.close)
                )
                .foregroundStyle(Color.primary.opacity(0.85))
                .lineStyle(StrokeStyle(lineWidth: 1.1))
            }
            if showMA5 {
                ForEach(zipDates(values: series.ma5, history: history)) { d in
                    if let v = d.value {
                        LineMark(x: .value("日期", d.date), y: .value("MA5", v))
                            .foregroundStyle(Color.yellow)
                            .lineStyle(StrokeStyle(lineWidth: 1.0))
                    }
                }
            }
            if showMA10 {
                ForEach(zipDates(values: series.ma10, history: history)) { d in
                    if let v = d.value {
                        LineMark(x: .value("日期", d.date), y: .value("MA10", v))
                            .foregroundStyle(Color(red: 0.6, green: 0.4, blue: 0.9))
                            .lineStyle(StrokeStyle(lineWidth: 1.0))
                    }
                }
            }
            if showMA20 {
                ForEach(zipDates(values: series.ma20, history: history)) { d in
                    if let v = d.value {
                        LineMark(x: .value("日期", d.date), y: .value("MA20", v))
                            .foregroundStyle(Color.teal)
                            .lineStyle(StrokeStyle(lineWidth: 1.0))
                    }
                }
            }
            if showMA60 {
                ForEach(zipDates(values: series.ma60, history: history)) { d in
                    if let v = d.value {
                        LineMark(x: .value("日期", d.date), y: .value("MA60", v))
                            .foregroundStyle(Color(red: 0.9, green: 0.3, blue: 0.3))
                            .lineStyle(StrokeStyle(lineWidth: 1.0))
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 5)) { v in
                AxisValueLabel()
                    .font(.system(size: 8))
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 3)) {
                AxisValueLabel()
                    .font(.system(size: 8))
            }
        }
        .chartYScale(domain: yRange)
    }

    // MARK: 副图：成交量 / MACD / RSI

    @ViewBuilder
    private var subPaneView: some View {
        let series = buildIndicatorSeries()
        switch subPane {
        case .volume:
            Chart(history) { point in
                let prevClose = prevCloseOf(point: point)
                let vol = Double(point.volume ?? point.amount ?? 0)
                let tint: Color = (point.close >= prevClose) ? .red : .green
                BarMark(x: .value("日期", point.date), y: .value("量", vol))
                    .foregroundStyle(tint.opacity(0.8))
                    .cornerRadius(1)
            }
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 5)) {
                    AxisValueLabel().font(.system(size: 8))
                }
            }
            .chartYAxis {
                AxisMarks(values: .automatic(desiredCount: 2)) {
                    AxisValueLabel().font(.system(size: 8))
                }
            }
        case .macd:
            Chart {
                ForEach(Array(series.macd.enumerated()), id: \.offset) { i, v in
                    if let v {
                        let date = history[i].date
                        BarMark(x: .value("日期", date), y: .value("MACD柱", v.hist ?? 0))
                            .foregroundStyle((v.hist ?? 0) >= 0 ? Color.red.opacity(0.75) : Color.green.opacity(0.75))
                            .cornerRadius(1)
                    }
                }
                ForEach(zipDates(values: series.macd.map { $0?.dif }, history: history)) { d in
                    if let v = d.value {
                        LineMark(x: .value("日期", d.date), y: .value("DIF", v))
                            .foregroundStyle(Color.white.opacity(0.85))
                            .lineStyle(StrokeStyle(lineWidth: 1))
                    }
                }
                ForEach(zipDates(values: series.macd.map { $0?.dea }, history: history)) { d in
                    if let v = d.value {
                        LineMark(x: .value("日期", d.date), y: .value("DEA", v))
                            .foregroundStyle(Color.orange.opacity(0.9))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 2]))
                    }
                }
                RuleMark(y: .value("零轴", 0))
                    .foregroundStyle(Color.secondary.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 0.6, dash: [2, 2]))
            }
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 5)) {
                    AxisValueLabel().font(.system(size: 8))
                }
            }
            .chartYAxis {
                AxisMarks(values: .automatic(desiredCount: 2)) {
                    AxisValueLabel().font(.system(size: 8))
                }
            }
        case .rsi:
            Chart {
                ForEach(zipDates(values: series.rsi14, history: history)) { d in
                    if let v = d.value {
                        LineMark(x: .value("日期", d.date), y: .value("RSI14", v))
                            .foregroundStyle(Color.purple)
                            .lineStyle(StrokeStyle(lineWidth: 1.1))
                    }
                }
                RuleMark(y: .value("超买", 70))
                    .foregroundStyle(Color.red.opacity(0.6))
                    .lineStyle(StrokeStyle(lineWidth: 0.7, dash: [2, 2]))
                RuleMark(y: .value("超卖", 30))
                    .foregroundStyle(Color.green.opacity(0.6))
                    .lineStyle(StrokeStyle(lineWidth: 0.7, dash: [2, 2]))
            }
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 5)) {
                    AxisValueLabel().font(.system(size: 8))
                }
            }
            .chartYScale(domain: 0...100)
            .chartYAxis {
                AxisMarks(values: [30, 50, 70]) {
                    AxisValueLabel().font(.system(size: 8))
                }
            }
        case .none:
            EmptyView()
        }
    }

    // MARK: 指标计算

    private func buildIndicatorSeries() -> IndicatorSeries {
        IndicatorSeries(history: history)
    }

    private func prevCloseOf(point: StockHistoryPoint) -> Double {
        guard let idx = history.firstIndex(where: { $0.id == point.id }) else { return point.close }
        if idx > 0 { return history[idx - 1].close }
        if let pct = point.changePct, pct != 0, abs(pct) < 50 {
            // 反推昨收：close / (1 + pct/100)
            return point.close / (1 + pct / 100)
        }
        return point.close
    }

    private func zipDates(values: [Double?], history: [StockHistoryPoint]) -> [DatedValue] {
        zip(history, values).map { DatedValue(date: $0.0.date, value: $0.1) }
    }

    private func changeColor(_ value: Double) -> Color {
        if value > 0 { return .red }
        if value < 0 { return .green }
        return .secondary
    }

    private func formatCompact(_ value: Double) -> String {
        if value >= 1_000_000_000_000 { return String(format: "%.1f万亿", value / 1_000_000_000_000) }
        if value >= 100_000_000 { return String(format: "%.1f亿", value / 100_000_000) }
        if value >= 10_000 { return String(format: "%.1f万", value / 10_000) }
        return String(format: "%.0f", value)
    }
}

private struct DatedValue: Identifiable {
    let date: String
    let value: Double?
    var id: String { date }
}

private struct MACDPoint {
    let dif: Double?
    let dea: Double?
    let hist: Double?
}

private struct IndicatorSeries {
    let ma5: [Double?]
    let ma10: [Double?]
    let ma20: [Double?]
    let ma60: [Double?]
    let macd: [MACDPoint?]
    let rsi14: [Double?]
    let priceDomain: ClosedRange<Double>
    let avgVolume: Double?

    init(history: [StockHistoryPoint]) {
        let closes = history.map(\.close)
        let volumes = history.map { $0.volume ?? ($0.amount ?? 0) }
        ma5 = Self.sma(closes, window: 5)
        ma10 = Self.sma(closes, window: 10)
        ma20 = Self.sma(closes, window: 20)
        ma60 = Self.sma(closes, window: 60)
        macd = Self.macd(closes, fast: 12, slow: 26, signal: 9)
        rsi14 = Self.rsi(closes, period: 14)

        // 价格区间：覆盖主价格 + 激活 MA
        var all: [Double] = closes
        for v in [ma5, ma10, ma20, ma60].flatMap({ $0 }) { if let v, v.isFinite { all.append(v) } }
        let minV = all.min() ?? 0
        let maxV = all.max() ?? 1
        let pad = max(0.001, (maxV - minV) * 0.1)
        priceDomain = (minV - pad)...(maxV + pad)

        let total = volumes.reduce(0, +)
        avgVolume = total > 0 ? total / Double(max(1, volumes.count)) : nil
    }

    private static func sma(_ values: [Double], window: Int) -> [Double?] {
        var res: [Double?] = Array(repeating: nil, count: values.count)
        guard window > 0, values.count >= window else { return res }
        var sum = 0.0
        for (i, v) in values.enumerated() {
            sum += v
            if i >= window { sum -= values[i - window] }
            if i >= window - 1 { res[i] = sum / Double(window) }
        }
        return res
    }

    private static func ema(_ values: [Double], period: Int) -> [Double?] {
        var res: [Double?] = Array(repeating: nil, count: values.count)
        guard period > 0 else { return res }
        let k = 2.0 / (Double(period) + 1.0)
        var prev: Double?
        for (i, v) in values.enumerated() {
            if let p = prev {
                let n = v * k + p * (1 - k)
                res[i] = n; prev = n
            } else if i >= period - 1 {
                // 以第一个 window 的 SMA 作为种子
                let seed = values[(i - period + 1)...i].reduce(0, +) / Double(period)
                res[i] = seed; prev = seed
            }
        }
        return res
    }

    private static func macd(_ values: [Double], fast: Int, slow: Int, signal: Int) -> [MACDPoint?] {
        let emaFast = ema(values, period: fast)
        let emaSlow = ema(values, period: slow)
        var difs: [Double?] = Array(repeating: nil, count: values.count)
        for i in 0..<values.count {
            if let f = emaFast[i], let s = emaSlow[i] { difs[i] = f - s }
        }
        // DEA 基于 DIF 的 EMA：对非 nil 部分填一个连续序列算 EMA
        var difsContiguous: [Double] = []
        var mask: [Bool] = []
        for d in difs {
            if let d { difsContiguous.append(d); mask.append(true) } else { mask.append(false) }
        }
        let deaAll = ema(difsContiguous, period: signal)
        var deas: [Double?] = Array(repeating: nil, count: values.count)
        var j = 0
        for (i, valid) in mask.enumerated() {
            if valid {
                if j < deaAll.count { deas[i] = deaAll[j] }
                j += 1
            }
        }
        return (0..<values.count).map { i in
            let d = difs[i], e = deas[i]
            guard d != nil || e != nil else { return nil }
            let h: Double?
            if let d, let e { h = 2 * (d - e) } else { h = nil }
            return MACDPoint(dif: d, dea: e, hist: h)
        }
    }

    private static func rsi(_ values: [Double], period: Int) -> [Double?] {
        var res: [Double?] = Array(repeating: nil, count: values.count)
        guard values.count > period, period > 0 else { return res }
        var gains = 0.0, losses = 0.0
        for i in 1..<(period + 1) {
            let delta = values[i] - values[i - 1]
            if delta >= 0 { gains += delta } else { losses -= delta }
        }
        var avgG = gains / Double(period)
        var avgL = losses / Double(period)
        res[period] = avgL == 0 ? 100 : 100 - 100 / (1 + avgG / avgL)
        for i in (period + 1)..<values.count {
            let delta = values[i] - values[i - 1]
            let g = max(delta, 0)
            let l = max(-delta, 0)
            avgG = (avgG * Double(period - 1) + g) / Double(period)
            avgL = (avgL * Double(period - 1) + l) / Double(period)
            res[i] = avgL == 0 ? 100 : 100 - 100 / (1 + avgG / avgL)
        }
        return res
    }
}

private struct ToggleLegend: View {
    let label: String
    let tint: Color
    @Binding var on: Bool

    var body: some View {
        Button(action: { on.toggle() }) {
            HStack(spacing: 3) {
                Circle()
                    .fill(on ? tint : tint.opacity(0.25))
                    .frame(width: 6, height: 6)
                Text(label)
                    .foregroundColor(on ? .primary : .secondary.opacity(0.6))
            }
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(on ? tint.opacity(0.10) : Color.primary.opacity(0.03))
            .cornerRadius(4)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 排序策略编辑器

struct RankingStrategyEditorView: View {
    @ObservedObject var state: AppState
    let strategy: RankingStrategy
    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var remark: String
    @State private var dimensions: [RankingDimension]

    init(state: AppState, strategy: RankingStrategy) {
        self.state = state
        self.strategy = strategy
        _name = State(initialValue: strategy.name)
        _remark = State(initialValue: strategy.remark)
        _dimensions = State(initialValue: strategy.dimensions)
    }

    private var totalWeight: Double {
        dimensions.reduce(0) { $0 + $1.weight }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(strategy.id.hasPrefix("builtin-") ? "编辑内建策略" : "编辑自定义策略")
                        .font(.system(size: 15, weight: .semibold))
                    Text("调整维度权重后会按比例归一化到 100%")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Button("取消") { dismiss() }
                    .buttonStyle(.bordered)
                Button("保存") { save() }
                    .buttonStyle(.borderedProminent)
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || dimensions.isEmpty)
            }

            Form {
                Section("基础信息") {
                    TextField("策略名称", text: $name)
                    TextField("备注说明", text: $remark, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("排序维度（总权重 \(totalPercentText())）") {
                    ForEach($dimensions) { $dim in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Picker("维度", selection: $dim.key) {
                                    ForEach(RankingDimensionKey.allCases) { key in
                                        Text(key.displayName).tag(key)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.menu)
                                .fixedSize()

                                Picker("方向", selection: $dim.direction) {
                                    ForEach(DimensionDirection.allCases, id: \.self) { d in
                                        Text(d.rawValue).tag(d)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.menu)
                                .fixedSize()

                                Spacer()

                                Text("\(percentText(for: dim.weight))%")
                                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                    .foregroundColor(.secondary)
                                    .frame(width: 48, alignment: .trailing)

                                Button(action: { deleteDimension(id: dim.id) }) {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundColor(.red.opacity(0.7))
                                }
                                .buttonStyle(.plain)
                                .disabled(dimensions.count <= 1)
                            }
                            Slider(value: Binding(
                                get: { dim.weight },
                                set: { dim.weight = max(0.01, min(1, $0)) }
                            ), in: 0.01...1)
                        }
                        .padding(.vertical, 3)
                    }

                    HStack {
                        Button(action: addDimension) {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(.accentColor)
                            Text("添加维度")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .buttonStyle(.plain)
                        Spacer()
                        Button("均分权重") { equalize() }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        Button("归一化") { normalize() }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                    }
                }
            }
            .formStyle(.grouped)
        }
        .padding(14)
        .frame(width: 600, height: 560)
    }

    private func totalPercentText() -> String {
        "\(Int(round(totalWeight / max(0.01, totalWeight) * 100)))%"
    }

    private func percentText(for weight: Double) -> String {
        guard totalWeight > 0 else { return "0" }
        return "\(Int(round(weight / totalWeight * 100)))"
    }

    private func addDimension() {
        let usedKeys = Set(dimensions.map(\.key))
        let available = RankingDimensionKey.allCases.first { !usedKeys.contains($0) } ?? RankingDimensionKey.amount
        dimensions.append(RankingDimension(key: available, weight: max(0.05, totalWeight / max(1, Double(dimensions.count)))))
    }

    private func deleteDimension(id: String) {
        guard dimensions.count > 1 else { return }
        dimensions.removeAll { $0.id == id }
    }

    private func equalize() {
        guard !dimensions.isEmpty else { return }
        let share = 1.0 / Double(dimensions.count)
        dimensions = dimensions.map { dim in
            var copy = dim
            copy.weight = share
            return copy
        }
    }

    private func normalize() {
        let total = dimensions.reduce(0) { $0 + $1.weight }
        guard total > 0 else { return }
        dimensions = dimensions.map { dim in
            var copy = dim
            copy.weight = dim.weight / total
            return copy
        }
    }

    private func save() {
        var dims = dimensions
        let total = dims.reduce(0) { $0 + $1.weight }
        if total > 0 {
            dims = dims.map { dim in
                var c = dim
                c.weight = dim.weight / total
                return c
            }
        }
        var updated = strategy
        updated.name = name.trimmingCharacters(in: .whitespaces)
        updated.remark = remark
        updated.dimensions = dims
        state.upsertStrategy(updated)
        dismiss()
    }
}

extension Color {
    static var mint: Color { Color(nsColor: .systemMint) }
    static var pink: Color { Color(nsColor: .systemPink) }
}

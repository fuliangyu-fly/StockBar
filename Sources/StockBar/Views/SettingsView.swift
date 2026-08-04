import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var context: AppContext
    @State private var searchText: String = ""
    @State private var searchResults: [StockSearchResult] = []
    @State private var isSearching = false
    @State private var newCode: String = ""
    @State private var newName: String = ""
    @State private var newMarket: String = "sh"
    @State private var newPositionCode: String = ""
    @State private var newPositionName: String = ""
    @State private var newPositionMarket: String = "sh"
    @State private var newPositionShares: Double = 0
    @State private var newPositionCost: Double = 0
    @State private var newPositionNote: String = ""

    private let service = EastMoneyService()

    var body: some View {
        TabView {
            stockListTab
                .tabItem { Label("股票", systemImage: "list.bullet") }
            positionTab
                .tabItem { Label("持仓", systemImage: "briefcase") }
            displayTab
                .tabItem { Label("显示", systemImage: "eye") }
            alertsTab
                .tabItem { Label("提醒", systemImage: "bell") }
            dataSourceTab
                .tabItem { Label("数据", systemImage: "antenna.radiowaves.left.and.right") }
        }
        .frame(width: 460, height: 460)
        .padding(.top, 8)
    }

    // MARK: - Stock List

    private var stockListTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("监控列表")
                .font(.headline)

            List {
                ForEach(context.state.config.stocks) { stock in
                    HStack {
                        Text(stock.name)
                            .frame(width: 64, alignment: .leading)
                        Text(stock.code)
                            .foregroundColor(.secondary)
                            .font(.caption)
                            .frame(width: 52, alignment: .leading)
                        Spacer()
                        Text(stock.market == "sh" ? "沪" : "深")
                            .foregroundColor(.secondary)
                            .font(.caption)
                            .frame(width: 20, alignment: .center)
                        Button(action: {
                            context.state.removeStock(byId: stock.id)
                            context.refreshQuotes()
                        }) {
                            Text("删除")
                                .font(.system(size: 11))
                                .foregroundColor(.red.opacity(0.7))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 2)
                }
            }
            .listStyle(.plain)
            .frame(minHeight: 80)

            // Search by name
            VStack(alignment: .leading, spacing: 4) {
                Text("搜索添加")
                    .font(.caption)
                    .foregroundColor(.secondary)

                HStack {
                    TextField("输入股票名称或代码…", text: $searchText)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { searchStocks() }

                    Button("搜索") { searchStocks() }
                        .disabled(searchText.isEmpty || isSearching)
                }

                if isSearching {
                    ProgressView().scaleEffect(0.7)
                }

                if !searchResults.isEmpty {
                    List(searchResults) { result in
                        HStack {
                            Text(result.name)
                                .frame(width: 64, alignment: .leading)
                            Text(result.code)
                                .foregroundColor(.secondary)
                                .font(.caption)
                            Spacer()
                            Text(result.market == "sh" ? "沪" : "深")
                                .foregroundColor(.secondary)
                                .font(.caption)
                            Button("添加") {
                                addSearchResult(result)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }
                    }
                    .listStyle(.plain)
                    .frame(height: 120)
                }
            }

            // Manual add
            HStack {
                TextField("代码", text: $newCode)
                    .frame(width: 70)
                TextField("名称", text: $newName)
                    .frame(width: 80)
                Picker("", selection: $newMarket) {
                    Text("沪").tag("sh")
                    Text("深").tag("sz")
                }
                .frame(width: 50)
                .labelsHidden()

                Button("添加") {
                    addStock()
                }
                .disabled(newCode.isEmpty || newName.isEmpty)
            }
        }
        .padding(.horizontal)
    }

    private var positionTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("持仓管理")
                .font(.headline)

            List {
                if context.state.config.positions.isEmpty {
                    Text("暂无持仓。持仓数据只保存在本机用户目录。")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    ForEach(context.state.config.positions) { position in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(position.name)
                                    .font(.system(size: 12, weight: .semibold))
                                    .frame(width: 72, alignment: .leading)
                                Text(position.code)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(position.market == "sh" ? "沪" : "深")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Button("删除") {
                                    context.state.removePosition(byId: position.id)
                                    context.refreshMarketAnalysis()
                                }
                                .font(.system(size: 11))
                                .foregroundColor(.red.opacity(0.75))
                                .buttonStyle(.plain)
                            }
                            HStack {
                                Stepper(
                                    "数量 \(formatPositionNumber(position.shares))",
                                    value: Binding(
                                        get: { position.shares },
                                        set: { value in
                                            context.state.updatePosition(position.id) { $0.shares = max(0, value) }
                                            context.refreshMarketAnalysis()
                                        }
                                    ),
                                    in: 0...100_000_000,
                                    step: position.shares >= 10_000 ? 1000 : 100
                                )
                                Stepper(
                                    "成本 \(String(format: "%.3f", position.costPrice))",
                                    value: Binding(
                                        get: { position.costPrice },
                                        set: { value in
                                            context.state.updatePosition(position.id) { $0.costPrice = max(0, value) }
                                            context.refreshMarketAnalysis()
                                        }
                                    ),
                                    in: 0...10_000,
                                    step: 0.01
                                )
                            }
                            .font(.caption)
                            TextField("备注", text: Binding(
                                get: { position.note },
                                set: { value in context.state.updatePosition(position.id) { $0.note = value } }
                            ))
                            .font(.caption)
                            .textFieldStyle(.roundedBorder)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .listStyle(.plain)

            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        TextField("代码", text: $newPositionCode)
                            .frame(width: 70)
                        TextField("名称", text: $newPositionName)
                            .frame(width: 100)
                        Picker("", selection: $newPositionMarket) {
                            Text("沪").tag("sh")
                            Text("深").tag("sz")
                        }
                        .frame(width: 50)
                        .labelsHidden()
                    }
                    HStack {
                        Stepper("数量 \(formatPositionNumber(newPositionShares))", value: $newPositionShares, in: 0...100_000_000, step: 100)
                        Stepper("成本 \(String(format: "%.3f", newPositionCost))", value: $newPositionCost, in: 0...10_000, step: 0.01)
                    }
                    TextField("备注", text: $newPositionNote)
                    Button("添加持仓") {
                        addPosition()
                    }
                    .disabled(newPositionCode.trimmingCharacters(in: .whitespaces).isEmpty || newPositionName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .buttonStyle(.borderedProminent)
                }
            } label: {
                Text("新增")
            }
        }
        .padding(.horizontal)
    }

    // MARK: - Display

    private var displayTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("显示设置")
                .font(.headline)

            Picker("菜单栏样式", selection: Binding(
                get: { context.state.config.displayMode },
                set: { context.state.updateDisplayMode($0) }
            )) {
                Text("纯色点").tag(DisplayMode.dot)
                Text("迷你文字").tag(DisplayMode.text)
            }
            .pickerStyle(.radioGroup)

            Stepper("轮询间隔: \(context.state.config.pollInterval) 秒",
                    value: Binding(
                        get: { context.state.config.pollInterval },
                        set: { context.state.updatePollInterval($0) }
                    ),
                    in: 1...10)

            Toggle("老板键 (Ctrl+Shift+H)", isOn: Binding(
                get: { context.state.config.bossKeyEnabled },
                set: { context.state.updateBossKey($0) }
            ))

            Text("按 Ctrl+Shift+H 隐藏/恢复菜单栏图标")
                .font(.caption)
                .foregroundColor(.secondary)

            Divider()

            Toggle("开机自动启动", isOn: Binding(
                get: { context.launchAtLogin },
                set: { context.launchAtLogin = $0 }
            ))

            Spacer()
        }
        .padding(.horizontal)
    }

    private var alertsTab: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("提醒中心")
                .font(.headline)

            Toggle("启用规则提醒", isOn: Binding(
                get: { context.state.config.alerts.enabled },
                set: { value in context.state.updateAlertSettings { $0.enabled = value } }
            ))

            Toggle("系统通知", isOn: Binding(
                get: { context.state.config.alerts.systemNotifications },
                set: { value in context.state.updateAlertSettings { $0.systemNotifications = value } }
            ))
            .disabled(!context.state.config.alerts.enabled)

            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    thresholdStepper(
                        "个股涨跌幅",
                        value: context.state.config.alerts.stockChangePctThreshold,
                        suffix: "%",
                        range: 1...15
                    ) { value in
                        context.state.updateAlertSettings { $0.stockChangePctThreshold = value }
                    }
                    thresholdStepper(
                        "相对大盘",
                        value: context.state.config.alerts.stockRelativePctThreshold,
                        suffix: "%",
                        range: 0.5...8
                    ) { value in
                        context.state.updateAlertSettings { $0.stockRelativePctThreshold = value }
                    }
                    thresholdStepper(
                        "个股量比",
                        value: context.state.config.alerts.stockVolumeRatioThreshold,
                        suffix: "x",
                        range: 1...5
                    ) { value in
                        context.state.updateAlertSettings { $0.stockVolumeRatioThreshold = value }
                    }
                }
            } label: {
                Text("自选股")
            }

            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    Stepper("成交额阈值: \(formatSettingsAmount(context.state.config.alerts.marketAmountThreshold))",
                            value: Binding(
                                get: { context.state.config.alerts.marketAmountThreshold },
                                set: { value in context.state.updateAlertSettings { $0.marketAmountThreshold = value } }
                            ),
                            in: 500_000_000_000...2_000_000_000_000,
                            step: 100_000_000_000)
                    Stepper("上涨家数: \(context.state.config.alerts.advancersThreshold)",
                            value: Binding(
                                get: { context.state.config.alerts.advancersThreshold },
                                set: { value in context.state.updateAlertSettings { $0.advancersThreshold = value } }
                            ),
                            in: 1000...5500,
                            step: 100)
                    Stepper("下跌家数: \(context.state.config.alerts.declinersThreshold)",
                            value: Binding(
                                get: { context.state.config.alerts.declinersThreshold },
                                set: { value in context.state.updateAlertSettings { $0.declinersThreshold = value } }
                            ),
                            in: 1000...5500,
                            step: 100)
                    Stepper("涨停/跌停: \(context.state.config.alerts.limitUpThreshold)/\(context.state.config.alerts.limitDownThreshold)",
                            onIncrement: {
                                context.state.updateAlertSettings {
                                    $0.limitUpThreshold += 5
                                    $0.limitDownThreshold += 2
                                }
                            },
                            onDecrement: {
                                context.state.updateAlertSettings {
                                    $0.limitUpThreshold = max(10, $0.limitUpThreshold - 5)
                                    $0.limitDownThreshold = max(2, $0.limitDownThreshold - 2)
                                }
                            })
                }
            } label: {
                Text("大盘")
            }

            Spacer()
        }
        .padding(.horizontal)
    }

    private var dataSourceTab: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("数据源管理")
                .font(.headline)

            Toggle("腾讯行情", isOn: Binding(
                get: { context.state.config.dataSources.tencentQuotes },
                set: { value in context.state.updateDataSourceSettings { $0.tencentQuotes = value } }
            ))
            Toggle("东方财富大盘/板块", isOn: Binding(
                get: { context.state.config.dataSources.eastMoneyMarket },
                set: { value in context.state.updateDataSourceSettings { $0.eastMoneyMarket = value } }
            ))
            Toggle("新浪行业备用源", isOn: Binding(
                get: { context.state.config.dataSources.sinaIndustry },
                set: { value in context.state.updateDataSourceSettings { $0.sinaIndustry = value } }
            ))
            Toggle("涨跌停池", isOn: Binding(
                get: { context.state.config.dataSources.limitPool },
                set: { value in context.state.updateDataSourceSettings { $0.limitPool = value } }
            ))
            Toggle("历史 K 线/成交额", isOn: Binding(
                get: { context.state.config.dataSources.historicalKLine },
                set: { value in context.state.updateDataSourceSettings { $0.historicalKLine = value } }
            ))

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                ForEach(context.state.marketAnalysis.sourceStatuses) { status in
                    HStack {
                        Text(status.name)
                            .frame(width: 120, alignment: .leading)
                        Text(status.state.rawValue)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(status.state == .ok ? .green : .orange)
                        Spacer()
                        Text(status.detail)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
            }

            Button("强制刷新数据") {
                context.refreshMarketAnalysis()
            }
            .buttonStyle(.borderedProminent)

            Spacer()
        }
        .padding(.horizontal)
    }

    // MARK: - Actions

    private func searchStocks() {
        let q = searchText.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return }
        isSearching = true
        Task {
            do {
                let results = try await service.searchStocks(query: q)
                await MainActor.run {
                    searchResults = results
                    isSearching = false
                }
            } catch {
                await MainActor.run {
                    isSearching = false
                }
            }
        }
    }

    private func addSearchResult(_ result: StockSearchResult) {
        let stock = StockConfig(code: result.code, market: result.market, name: result.name)
        context.state.addStock(stock)
        searchResults = []
        context.refreshQuotes()
    }

    private func addStock() {
        let code = newCode.trimmingCharacters(in: .whitespaces)
        let name = newName.trimmingCharacters(in: .whitespaces)
        guard !code.isEmpty, !name.isEmpty else { return }
        let stock = StockConfig(code: code, market: newMarket, name: name)
        context.state.addStock(stock)
        newCode = ""
        newName = ""
        context.refreshQuotes()
    }

    private func addPosition() {
        let code = newPositionCode.trimmingCharacters(in: .whitespaces)
        let name = newPositionName.trimmingCharacters(in: .whitespaces)
        guard !code.isEmpty, !name.isEmpty else { return }
        context.state.addPosition(PortfolioPosition(
            code: code,
            market: newPositionMarket,
            name: name,
            shares: newPositionShares,
            costPrice: newPositionCost,
            note: newPositionNote
        ))
        newPositionCode = ""
        newPositionName = ""
        newPositionShares = 0
        newPositionCost = 0
        newPositionNote = ""
        context.refreshMarketAnalysis()
    }

    private func thresholdStepper(
        _ title: String,
        value: Double,
        suffix: String,
        range: ClosedRange<Double>,
        update: @escaping (Double) -> Void
    ) -> some View {
        Stepper(
            "\(title): \(String(format: "%.1f", value))\(suffix)",
            value: Binding(
                get: { value },
                set: update
            ),
            in: range,
            step: 0.5
        )
    }

    private func formatSettingsAmount(_ value: Double) -> String {
        if value >= 1_000_000_000_000 {
            return String(format: "%.1f万亿", value / 1_000_000_000_000)
        }
        return String(format: "%.0f亿", value / 100_000_000)
    }

    private func formatPositionNumber(_ value: Double) -> String {
        if value >= 10_000 {
            return String(format: "%.1f万", value / 10_000)
        }
        return String(format: "%.0f", value)
    }
}

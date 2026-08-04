# StockBar — macOS 菜单栏股票工具设计草案

一个 macOS 菜单栏 App，用于低打扰地关注公开市场行情，并在独立窗口中查看市场分析。

## 菜单栏层

| 设计点 | 效果 |
|--------|------|
| **纯色点模式** | 一个 8x8 的圆点，红涨绿跌灰平，像系统指示器 |
| **迷你文字模式** | 紧凑格式如 `1850↑1.2%`，字号比系统菜单栏文字还小一点 |
| **快捷隐藏** | 全局快捷键（如 `Ctrl+Shift+H`）一键隐藏/恢复菜单栏图标 |
| **无 Dock 图标** | `LSUIElement = YES`，Dock 和 Cmd+Tab 里都不出现，只在菜单栏存活 |

## 弹出面板层

| 设计点 | 效果 |
|--------|------|
| **分时图** | 点击菜单栏图标弹出面板，顶部显示当天分钟级分时走势图（Swift Charts LineMark），一目了然 |
| **紧凑布局** | 不需要窗口标题栏、不需要大标题，一个卡片式面板：图 + 价格列表 |
| **点击外部自动消失** | MenuBarExtra 的默认行为，点击菜单栏以外区域自动关闭，不残留窗口 |
| **半透明毛玻璃** | 弹出面板用 `.menuBarExtraStyle(.window)` + 毛玻璃材质，融入系统风格不突兀 |

## 弹出面板布局

```
┌─────────────────────────────┐
│  ● 示例标的  3.120  +1.09%   │  ← 名称 + 价格 + 涨跌幅
│  ┌─────────────────────────┐│
│  │    分时走势图            ││  ← Swift Charts 分时图
│  │    ╱╲  ╱╲              ││
│  │   ╱  ╲╱  ╲╱╲           ││
│  │  ╱          ╲           ││
│  │ 09:30   11:30  15:00    ││
│  └─────────────────────────┘│
│  ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ │
│  ▲ 示例ETF     2.510 +2.1% │  ← 其他标的（紧凑列表）
│  ▼ 示例指数    4.220 -0.8% │
│  ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ ─ │
│  设置…  │  退出              │
└─────────────────────────────┘
```

## 数据接口

### 实时行情（HTTP 轮询，2 秒间隔）

```
GET https://push2.eastmoney.com/api/qt/stock/get
  ?secid=1.510300
  &fields=f43,f44,f45,f46,f47,f48,f50,f57,f58,f60,f169,f170,f171
```

### 分时数据（当日分钟线）

```
GET https://push2his.eastmoney.com/api/qt/stock/trends2/get
  ?secid=1.510300
  &fields1=f1,f2,f3,f4,f5,f6,f7,f8,f9,f10,f11,f12,f13
  &fields2=f51,f52,f53,f54,f55,f56,f57,f58
  &ndays=1
  &iscr=0
```

secid 格式：`1.XXXXXX`（上交所）、`0.XXXXXX`（深交所）

## 文件结构

```
StockBar/
  Package.swift
  Sources/StockBar/
    StockBarApp.swift           # @main, MenuBarExtra, LSUIElement
    Models/
      StockQuote.swift          # 实时行情模型
      TrendPoint.swift          # 分时数据点模型
      StockConfig.swift         # 股票配置
      AppState.swift            # ObservableObject 全局状态
    Services/
      EastMoneyService.swift    # 实时行情 + 分时数据 HTTP 请求
      StockPoller.swift         # Timer 轮询，.common runloop
    Views/
      MenuBarContentView.swift  # 弹出面板主体
      TrendChartView.swift      # 分时图（Swift Charts）
      StockRowView.swift        # 单行股票信息
      SettingsView.swift        # 设置窗口
    Resources/
      stocks.json               # 默认股票配置
```

## 技术要点

- **Swift Charts**：macOS 13+ 原生支持，`LineMark` + `AreaMark` 画分时图，零依赖
- **LSUIElement**：在 `Info.plist` 中设置，隐藏 Dock 图标
- **老板键**：`NSEvent.addGlobalMonitorForEvents` 监听全局快捷键
- **菜单栏图标**：动态生成 `NSImage`（纯色圆点）或 `Text`（迷你文字），根据涨跌变色
- **Timer**：`.common` runloop mode 确保菜单打开时定时器不暂停

## 实现顺序

1. 项目骨架 + LSUIElement + MenuBarExtra
2. 数据模型 + EastMoney 实时行情解析
3. 分时数据获取 + Swift Charts 图表
4. 菜单栏显示模式切换（纯色点/迷你文字）
5. 弹出面板 UI（图表 + 股票列表）
6. 老板键 + 设置窗口
7. 启动项、错误处理、多股票切换

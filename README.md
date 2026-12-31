# StockBar

<p align="center">
  <img src="Assets/logo.svg" width="128" height="128" alt="StockBar logo">
</p>

<p align="center">
  <b>一个面向 macOS 的轻量级菜单栏股票盯盘与市场分析工具。</b>
</p>

<p align="center">
  <a href="README.en.md">English</a> ·
  <a href="docs/PRIVACY.md">隐私说明</a> ·
  <a href="docs/DATA_SOURCES.md">数据源</a> ·
  <a href="docs/BUILD.md">构建</a>
</p>

StockBar 是一个原生 Swift / SwiftUI macOS 菜单栏应用，用来在日常工作中低打扰地关注 A 股自选股，并在独立分析窗口里查看大盘、板块、情绪、美股、宏观、资讯和历史复盘。

它只整理公开行情和客观榜单，不提供买卖建议、不预测涨跌、不做自动交易。

## 功能

- 菜单栏小窗：极简自选股盯盘，默认只展示涨跌数字和必要行情。
- 大盘分析窗口：指数、成交额、涨跌家数、涨跌停、短线情绪、板块热力图、板块持续性、板块资金流。
- 个股研究：自选股 K 线、估值/财务摘要、新闻、公告、研报、资金流观察。
- 板块研究：板块强度评分、板块详情、真实成分股/活跃股、关联新闻。
- 美股与宏观：全球指数、美股历史、美股行业 ETF、跨市场指标。
- 资讯雷达：市场快讯、自选股事件、板块关联事件分类展示。
- 持仓管理：本地维护数量、成本价和备注，在菜单栏实时展示单只及合计当日收益，并在分析页展示市值、浮盈亏和行业暴露。
- 历史复盘：盘中快照、每日记录、规则验证、Markdown 复盘导出、SQLite 镜像。
- 本地优先：配置、历史、复盘和资料库默认写入用户数据目录，避免进入源码仓库。

## 截图与设计

当前仓库包含可编辑 SVG 图标：[Assets/logo.svg](Assets/logo.svg) 和 app icon 源文件 [Assets/AppIcon.svg](Assets/AppIcon.svg)。

推荐截图位置：

- `docs/screenshots/menu-bar.png`
- `docs/screenshots/analysis-window.png`

## 安装与运行

```bash
swift build
.build/debug/StockBar
```

如果你要生成可双击运行的 app bundle，可以先使用仓库中的 `StockBar.app` 结构作为本地调试容器，或者自行打包发布。构建产物和 app bundle 已在 `.gitignore` 中排除。

## 用户数据位置

StockBar 不会把用户配置、复盘文档、SQLite 历史或本地研报默认写入项目源码目录。

默认数据目录：

```text
~/Library/Application Support/StockBar/
  stocks.json
  market-history.json
  market-history.sqlite
  Reports/
  Research/
```

如果 app 被安装到源码目录之外，并且安装目录可写，应用会优先使用 app 旁边的 `StockBarData/`。如果 app 位于源码仓库内，则自动回退到 `Application Support`，避免数据泄露到 git。

## 数据源

StockBar 使用公开网页接口和公开行情接口，包括腾讯行情、东方财富行情/板块/涨跌停/全球指数、Nasdaq ETF 数据等。数据可能延迟、缺失或受上游限流影响。

详见 [docs/DATA_SOURCES.md](docs/DATA_SOURCES.md)。

## 隐私

StockBar 是本地应用，不需要账号登录，也不会主动上传你的自选股、持仓、复盘文档或本地资料。所有本地生成数据默认存放在用户目录。

详见 [docs/PRIVACY.md](docs/PRIVACY.md)。

## 免责声明

本项目仅用于展示公开行情和客观聚合指标，不构成投资建议。任何投资决策都应由用户自行判断并承担风险。

## 许可证

MIT License。详见 [LICENSE](LICENSE)。

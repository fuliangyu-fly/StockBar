# StockBar

<p align="center">
  <img src="Assets/logo.svg" width="128" height="128" alt="StockBar logo">
</p>

<p align="center">
  <b>A lightweight macOS menu bar app for watchlists and market analysis.</b>
</p>

<p align="center">
  <a href="README.md">简体中文</a> ·
  <a href="docs/PRIVACY.en.md">Privacy</a> ·
  <a href="docs/DATA_SOURCES.en.md">Data Sources</a> ·
  <a href="docs/BUILD.en.md">Build</a>
</p>

StockBar is a native Swift / SwiftUI macOS menu bar application. It keeps a compact A-share watchlist in the menu bar and provides a larger analysis window for market breadth, turnover, sectors, short-term sentiment, US markets, macro indicators, news, and local review notes.

StockBar only presents public market data and objective aggregated indicators. It does not provide trading advice, price predictions, automated trading, or recommendations.

## Features

- Compact menu bar watchlist with minimal price and percentage changes.
- Market analysis window with indexes, turnover, breadth, limit-up/limit-down counts, sentiment, sector heatmaps, persistence, and capital flows.
- Stock detail research for watchlist names: historical prices, valuation and fundamentals summary, news, announcements, reports, and fund-flow observations.
- Sector research: strength scores, detail panels, real constituents or active stocks, and related events.
- US and macro views: global indexes, US history, US sector ETFs, and cross-market indicators.
- News radar: grouped market news, watchlist events, and sector-linked events.
- Position management: maintain local shares, cost prices, and notes, review real-time per-stock and total daily P/L in the menu bar, and inspect market value, P/L, and sector exposure in the analysis window.
- Local reviews: intraday snapshots, daily history, rule validation, Markdown exports, and SQLite mirrors.
- Local-first storage: user configuration, history, reviews, and research documents are stored outside the source tree by default.

## Screenshots And Design

The repository includes an editable SVG logo [Assets/logo.svg](Assets/logo.svg) and an app icon source file [Assets/AppIcon.svg](Assets/AppIcon.svg).

Suggested screenshot paths:

- `docs/screenshots/menu-bar.png`
- `docs/screenshots/analysis-window.png`

## Run Locally

```bash
swift build
.build/debug/StockBar
```

If you need a double-clickable app bundle, use your own packaging flow or the local `StockBar.app` structure during development. Build outputs and app bundles are ignored by git.

## User Data Location

StockBar does not write user configuration, reviews, SQLite history, or local research documents into the source tree by default.

Default data directory:

```text
~/Library/Application Support/StockBar/
  stocks.json
  market-history.json
  market-history.sqlite
  Reports/
  Research/
```

If the app is installed outside the source repository and that directory is writable, StockBar may use a sibling `StockBarData/` directory next to the app bundle. When the app is run from the source repository, it falls back to `Application Support` to avoid committing private data.

## Data Sources

StockBar uses public web and market endpoints, including Tencent quotes, EastMoney quotes/sectors/limit pools/global indexes, and Nasdaq ETF data. Data may be delayed, missing, or rate-limited by upstream providers.

See [docs/DATA_SOURCES.en.md](docs/DATA_SOURCES.en.md).

## Privacy

StockBar is a local app. It does not require an account and does not upload your watchlist, positions, review documents, or local research files.

See [docs/PRIVACY.en.md](docs/PRIVACY.en.md).

## Disclaimer

This project is for presenting public market data and objective aggregated indicators only. It is not investment advice. Users are responsible for their own decisions and risks.

## License

MIT License. See [LICENSE](LICENSE).

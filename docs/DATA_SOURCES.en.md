# Data Sources

StockBar uses public web and market endpoints. All data may be delayed, missing, rate-limited, unavailable, or changed by upstream providers.

## Data Categories

| Category | Usage |
| --- | --- |
| Tencent quotes | Watchlist quotes, index quotes, minute trends |
| EastMoney quotes | Sector rankings, turnover rankings, market distribution, broad ETFs, valuation summaries |
| EastMoney limit pools | Limit-up, limit-down, broken boards, consecutive boards, short-term sentiment |
| EastMoney global markets | Global indexes and historical US/HK index data |
| Nasdaq ETF | US sector ETF quotes and historical data |
| EastMoney news/data center | Market news, stock news, announcements, and reports |

## Delay

StockBar is not a trading terminal. Data is usually refreshed from seconds to minutes depending on upstream endpoints.

## Failure And Fallback

Upstream endpoints may fail due to networking, rate limits, schema changes, or anti-abuse protection. The app surfaces partial failures in the data source and data quality panels and keeps available data when possible.

## Compliance Boundary

StockBar only presents public data and objective aggregated indicators. It does not provide trading advice, predictions, recommendations, target prices, or automated trading.

# Contributing

Thanks for helping improve StockBar.

## Development

```bash
swift build
swift test
```

The project currently has no external Swift package dependencies. Keep user data, screenshots with private watchlists, reports, SQLite files, and app bundles out of commits.

## Pull Requests

Before opening a pull request:

- Run `swift build`.
- Keep changes focused and explain the user-facing impact.
- Do not add trading recommendations, price predictions, automated trading, or target-price features.
- Update Chinese and English documentation when behavior changes.
- Keep local user data outside the repository.

## Data Source Changes

When changing data sources:

- Prefer public endpoints that do not require credentials.
- Show failures or degraded states instead of silently inventing data.
- Keep request rates conservative.
- Document source behavior in `docs/DATA_SOURCES.md` and `docs/DATA_SOURCES.en.md`.

## Disclaimer

StockBar is for public market data display and objective analysis only. Contributions should preserve that boundary.

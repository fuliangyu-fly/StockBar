# Privacy

StockBar is a local macOS application. It does not require an account and does not actively upload user data.

## Locally Stored Data

Default directory:

```text
~/Library/Application Support/StockBar/
```

It may contain:

- `stocks.json`: watchlist, display settings, alert settings, and optional position configuration.
- `market-history.json`: market snapshots and alert history.
- `market-history.sqlite`: SQLite mirror of historical data.
- `Reports/`: generated Markdown market reviews.
- `Research/`: local research documents placed by the user.

## Network Requests

The app requests quotes, sectors, limit pools, news, announcements, reports, and global market data from public market data endpoints. It does not actively send local reviews, position costs, SQLite files, or local research documents.

## Source Tree Protection

The app avoids writing user data into the source tree. The repository also ignores common local data directories and database files through `.gitignore`.

## Delete Local Data

After quitting the app, delete the following directory to clear local data:

```text
~/Library/Application Support/StockBar/
```

The app will recreate default configuration on the next launch.

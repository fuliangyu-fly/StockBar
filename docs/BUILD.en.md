# Build And Run

## Requirements

- macOS 13 or later
- Xcode 15 or later
- Swift 5.9 or later

## Run Locally

```bash
swift build
.build/debug/StockBar
```

## Development App Bundle

The local `StockBar.app` bundle is a development container and is ignored by git. After building, you can sync the binary manually:

```bash
cp .build/debug/StockBar StockBar.app/Contents/MacOS/StockBar
open StockBar.app
```

## User Data

Build and runtime data is not written into the source tree by default. The default data location is:

```text
~/Library/Application Support/StockBar/
```

See [PRIVACY.en.md](PRIVACY.en.md).

# 构建与运行

## 环境要求

- macOS 13 或更高版本
- Xcode 15 或更高版本
- Swift 5.9 或更高版本

## 本地运行

```bash
swift build
.build/debug/StockBar
```

## 调试 app bundle

仓库中的 `StockBar.app` 仅作为本地开发调试容器，已被 `.gitignore` 忽略。构建后可以手动同步二进制：

```bash
cp .build/debug/StockBar StockBar.app/Contents/MacOS/StockBar
open StockBar.app
```

## 用户数据

构建与运行不会把用户数据写入源码目录。默认数据位置：

```text
~/Library/Application Support/StockBar/
```

详见 [PRIVACY.md](PRIVACY.md)。

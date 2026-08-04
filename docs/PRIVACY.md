# 隐私说明

StockBar 是本地 macOS 应用，不需要账号登录，也不会主动上传用户数据。

## 本地保存的数据

默认目录：

```text
~/Library/Application Support/StockBar/
```

可能包含：

- `stocks.json`：自选股、展示设置、提醒设置、持仓配置。
- `market-history.json`：大盘快照和提醒历史。
- `market-history.sqlite`：历史数据的 SQLite 镜像。
- `Reports/`：自动或手动生成的 Markdown 复盘。
- `Research/`：用户放入的本地研报或资料。

## 网络请求

应用会向公开行情与资讯数据源请求行情、板块、涨跌停、新闻、公告、研报和全球市场数据。请求中不会主动附带本地复盘、持仓成本、SQLite 文件或本地资料。

## 源码目录保护

应用会避免把用户数据写入源码目录。仓库也通过 `.gitignore` 排除常见本地数据目录和数据库文件。

## 删除数据

退出应用后，可以删除以下目录来清除本地数据：

```text
~/Library/Application Support/StockBar/
```

删除后应用会在下次启动时重新创建默认配置。

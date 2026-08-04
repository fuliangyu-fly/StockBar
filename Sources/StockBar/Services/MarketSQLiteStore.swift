import Foundation
import SQLite3

final class MarketSQLiteStore {
    static let shared = MarketSQLiteStore()

    private let url: URL
    private let queue = DispatchQueue(label: "StockBar.MarketSQLiteStore")

    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("StockBar")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        url = dir.appendingPathComponent("market-history.sqlite")
        queue.sync {
            initialize()
        }
    }

    func record(payload: MarketHistoryPayload) {
        queue.sync {
            guard let db = open() else { return }
            defer { sqlite3_close(db) }
            exec(db, "BEGIN TRANSACTION")
            if let latest = payload.intraday.last {
                exec(db, """
                INSERT OR REPLACE INTO intraday
                (id, timestamp, total_amount, advancers, decliners, unchanged, limit_up, limit_down, temperature, top_sectors)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """, [
                    latest.id,
                    iso(latest.timestamp),
                    latest.totalAmount,
                    latest.advancers,
                    latest.decliners,
                    latest.unchanged,
                    latest.limitUpCount,
                    latest.limitDownCount,
                    latest.temperature,
                    latest.topSectors.joined(separator: ","),
                ])
            }
            if let latest = payload.daily.last {
                exec(db, """
                INSERT OR REPLACE INTO daily
                (date, total_amount, advancers, decliners, limit_up, limit_down, temperature, top_sectors)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """, [
                    latest.date,
                    latest.totalAmount,
                    latest.advancers,
                    latest.decliners,
                    latest.limitUpCount,
                    latest.limitDownCount,
                    latest.temperature,
                    latest.topSectors.joined(separator: ","),
                ])
            }
            for alert in payload.alerts.suffix(10) {
                exec(db, """
                INSERT OR IGNORE INTO alerts
                (id, timestamp, title, detail, level)
                VALUES (?, ?, ?, ?, ?)
                """, [alert.id, iso(alert.timestamp), alert.title, alert.detail, alert.level])
            }
            for health in payload.sourceHealth.suffix(20) {
                exec(db, """
                INSERT OR IGNORE INTO source_health
                (id, timestamp, source_id, name, state, detail)
                VALUES (?, ?, ?, ?, ?, ?)
                """, [health.id, iso(health.timestamp), health.sourceId, health.name, health.state, health.detail])
            }
            exec(db, "COMMIT")
        }
    }

    private func initialize() {
        guard let db = open() else { return }
        defer { sqlite3_close(db) }
        exec(db, """
        CREATE TABLE IF NOT EXISTS intraday (
            id TEXT PRIMARY KEY,
            timestamp TEXT,
            total_amount REAL,
            advancers INTEGER,
            decliners INTEGER,
            unchanged INTEGER,
            limit_up INTEGER,
            limit_down INTEGER,
            temperature INTEGER,
            top_sectors TEXT
        )
        """)
        exec(db, """
        CREATE TABLE IF NOT EXISTS daily (
            date TEXT PRIMARY KEY,
            total_amount REAL,
            advancers INTEGER,
            decliners INTEGER,
            limit_up INTEGER,
            limit_down INTEGER,
            temperature INTEGER,
            top_sectors TEXT
        )
        """)
        exec(db, """
        CREATE TABLE IF NOT EXISTS alerts (
            id TEXT PRIMARY KEY,
            timestamp TEXT,
            title TEXT,
            detail TEXT,
            level TEXT
        )
        """)
        exec(db, """
        CREATE TABLE IF NOT EXISTS source_health (
            id TEXT PRIMARY KEY,
            timestamp TEXT,
            source_id TEXT,
            name TEXT,
            state TEXT,
            detail TEXT
        )
        """)
    }

    private func open() -> OpaquePointer? {
        var db: OpaquePointer?
        guard sqlite3_open(url.path, &db) == SQLITE_OK else { return nil }
        return db
    }

    private func exec(_ db: OpaquePointer, _ sql: String, _ values: [Any] = []) {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { return }
        defer { sqlite3_finalize(statement) }
        for (idx, value) in values.enumerated() {
            bind(statement, index: Int32(idx + 1), value: value)
        }
        _ = sqlite3_step(statement)
    }

    private func bind(_ statement: OpaquePointer?, index: Int32, value: Any) {
        switch value {
        case let value as String:
            sqlite3_bind_text(statement, index, value, -1, SQLITE_TRANSIENT)
        case let value as Int:
            sqlite3_bind_int64(statement, index, sqlite3_int64(value))
        case let value as Double:
            sqlite3_bind_double(statement, index, value)
        default:
            sqlite3_bind_null(statement, index)
        }
    }

    private func iso(_ date: Date) -> String {
        ISO8601DateFormatter().string(from: date)
    }
}

private let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

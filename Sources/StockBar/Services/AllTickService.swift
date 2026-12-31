import Foundation

/// AllTick (https://github.com/alltick/alltick-realtime-forex-crypto-stock-tick-finance-websocket-api)
/// 免费版 HTTP 轻封装：作为 EastMoney 的冷备/跨源校验源，不替代主源。
///
/// 免费版硬性限制（文档承诺）：
/// - 所有 HTTP 接口合计：1 分钟 10 次；每天最大 1000 次。
/// - /trade-tick：每 10 秒 1 次；单次最多 5 个 code。
/// - /batch-kline：每 10 秒 1 次；单次最多 5 组（1 code + 1 kline_type = 1 组）。
/// - /kline：每 10 秒 1 次；单产品，最多 500 根 K。
/// 因此仅用于分钟级低频回填 / 关键节点校验，不可作为主力行情源。
final class AllTickService {
    static let shared = AllTickService()

    private let stockBase = URL(string: "https://quote.alltick.co/quote-stock-b-api")!
    private let commodityBase = URL(string: "https://quote.alltick.co/quote-b-api")!
    private let session: URLSession
    /// 节流器：免费版全局最小 6s / 请求，保证 1 分钟不超过 10 次。
    private let minimumInterval: TimeInterval = 6.0
    private var lastRequestAt: Date = .distantPast
    private let queue = DispatchQueue(label: "stock-bar.alltick")

    init(session: URLSession = .shared) {
        let config = session.configuration.copy() as! URLSessionConfiguration
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 30
        config.httpAdditionalHeaders = [
            "User-Agent": "stock-bar-macOS/1.0 (+https://alltick.co)"
        ]
        self.session = URLSession(configuration: config)
    }

    // MARK: - Helpers

    private func traceId() -> String {
        "sb-\(Int(Date().timeIntervalSince1970))-\(UUID().uuidString.prefix(8))"
    }

    /// 按最小请求间隔节流。免费计划总预算 1000 次/天，宁可慢也不要被限流。
    private func throttleIfNeeded() async {
        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            queue.sync {
                let now = Date()
                let delta = now.timeIntervalSince(self.lastRequestAt)
                if delta < self.minimumInterval {
                    let wait = self.minimumInterval - delta
                    self.queue.asyncAfter(deadline: .now() + wait) {
                        self.lastRequestAt = Date()
                        cont.resume()
                    }
                } else {
                    self.lastRequestAt = now
                    cont.resume()
                }
            }
        }
    }

    private func jsonString(_ obj: [String: Any]) throws -> String {
        let data = try JSONSerialization.data(withJSONObject: obj, options: [.sortedKeys])
        guard let s = String(data: data, encoding: .utf8) else {
            throw AllTickError.encodingFailed
        }
        return s
    }

    private func urlEncodeQuery(_ payload: [String: Any]) throws -> String {
        let s = try jsonString(payload)
        guard let encoded = s.addingPercentEncoding(withAllowedCharacters: .alphanumerics) else {
            throw AllTickError.encodingFailed
        }
        return encoded
    }

    /// 选择股票类或商品类端点。AllTick 的 A 股 code 形如 `600519.SH` / `000001.SZ`，
    /// 商品类为裸大写代码（GOLD / SILVER / USOIL / UKOIL / COPPER / NICKEL ...）。
    private enum EndpointFamily {
        case stock
        case commodity
    }

    private func family(for code: String) -> EndpointFamily {
        let upper = code.uppercased()
        if upper.hasSuffix(".SH") || upper.hasSuffix(".SZ")
            || upper.hasSuffix(".HK") || upper.hasSuffix(".US") {
            return .stock
        }
        return .commodity
    }

    private func baseURL(for code: String) -> URL {
        family(for: code) == .stock ? stockBase : commodityBase
    }

    // MARK: - 最新成交价（trade-tick）

    /// 批量查询最新成交价。免费版单次最多 5 个 code；如果超出会被截断为前 5 个并返回 warning。
    func fetchLatestTrades(codes: [String], token: String) async throws -> (ticks: [AllTickTick], truncated: Bool) {
        guard !token.isEmpty else { throw AllTickError.tokenMissing }
        guard !codes.isEmpty else { return ([], false) }
        let uniqueCodes = Array(NSOrderedSet(array: codes.map { $0.uppercased() })) as! [String]
        let truncated: Bool
        let batchCodes: [String]
        if uniqueCodes.count > 5 {
            batchCodes = Array(uniqueCodes.prefix(5))
            truncated = true
        } else {
            batchCodes = uniqueCodes
            truncated = false
        }

        await throttleIfNeeded()

        let symbolList: [[String: Any]] = batchCodes.map { ["code": $0] }
        let payload: [String: Any] = [
            "trace": traceId(),
            "data": ["symbol_list": symbolList]
        ]
        // 5 个 code 通常是混合族（股票 + 商品）：AllTick 两类接口地址不同，
        // 这里按第一个 code 的族选端点，跨族时建议由调用方分批。
        let representative = batchCodes.first ?? ""
        let base = baseURL(for: representative)
        let q = try urlEncodeQuery(payload)
        guard let url = URL(string: "\(base.absoluteString)/trade-tick?token=\(token)&query=\(q)") else {
            throw AllTickError.invalidURL
        }
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        let (data, resp) = try await session.data(for: req)
        try validate(resp: resp, data: data)
        let wrapper = try JSONDecoder().decode(AllTickEnvelope<AllTickTickList>.self, from: data)
        guard wrapper.ret == 200 else {
            throw AllTickError.serviceError(code: wrapper.ret, msg: wrapper.msg)
        }
        return (wrapper.data.tick_list, truncated)
    }

    // MARK: - 批量 K 线（batch-kline，最新 2 根）

    struct BatchKLineRequest: Hashable {
        var code: String
        var klineType: Int
        /// 最新 2 根接口，免费版固定最多 2 根。
        var num: Int = 2
    }

    /// 批量查询最新两根 K。免费版单次最多 5 组（=sum of requests）。
    func fetchBatchKLines(requests: [BatchKLineRequest], token: String) async throws -> (klines: [AllTickBatchKLine], truncated: Bool) {
        guard !token.isEmpty else { throw AllTickError.tokenMissing }
        guard !requests.isEmpty else { return ([], false) }
        let unique = Array(NSOrderedSet(array: requests)) as! [BatchKLineRequest]
        let truncated = unique.count > 5
        let batch = truncated ? Array(unique.prefix(5)) : unique

        await throttleIfNeeded()

        let dataList: [[String: Any]] = batch.map { r in
            [
                "code": r.code.uppercased(),
                "kline_type": r.klineType,
                "kline_timestamp_end": 0,
                "query_kline_num": max(1, min(2, r.num)),
                "adjust_type": 0
            ] as [String: Any]
        }
        let payload: [String: Any] = [
            "trace": traceId(),
            "data": ["data_list": dataList]
        ]
        // 选族：选第一个 code 的族。跨族建议分批。
        let rep = batch.first?.code ?? ""
        let base = baseURL(for: rep)
        guard let url = URL(string: "\(base.absoluteString)/batch-kline?token=\(token)") else {
            throw AllTickError.invalidURL
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
        let (data, resp) = try await session.data(for: req)
        try validate(resp: resp, data: data)
        let wrapper = try JSONDecoder().decode(AllTickEnvelope<AllTickBatchKLineList>.self, from: data)
        guard wrapper.ret == 200 else {
            throw AllTickError.serviceError(code: wrapper.ret, msg: wrapper.msg)
        }
        return (wrapper.data.kline_list, truncated)
    }

    // MARK: - 健康检查

    /// 在正式数据请求前，用一个轻量 trade-tick 做 token/连通性验证。3 次以内失败返回 false。
    func probeHealth(codes: [String], token: String) async -> AllTickSourceHealth {
        guard !token.isEmpty else {
            return .init(state: .misconfigured, detail: "AllTick token 为空")
        }
        do {
            let res = try await fetchLatestTrades(codes: Array(codes.prefix(2)), token: token)
            if res.ticks.isEmpty {
                return .init(state: .degraded, detail: "已连通，但返回 ticks 为空")
            }
            return .init(state: .ok, detail: "连通正常，返回 \(res.ticks.count) 条 tick")
        } catch {
            return .init(state: .failed, detail: "健康检查失败：\(error.localizedDescription)")
        }
    }

    // MARK: - Validations

    private func validate(resp: URLResponse, data: Data) throws {
        guard let http = resp as? HTTPURLResponse else {
            throw AllTickError.transportError(msg: "非 HTTP 响应")
        }
        guard (200..<300).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? "n/a"
            throw AllTickError.httpError(status: http.statusCode, body: String(body.prefix(300)))
        }
    }
}

// MARK: - Types

struct AllTickTick: Decodable, Hashable {
    let code: String
    let seq: String?
    let tick_time: String?
    let price: String
    let volume: String?
    let turnover: String?
    let trade_direction: Int?
}

private struct AllTickTickList: Decodable {
    let tick_list: [AllTickTick]
}

struct AllTickKLinePoint: Decodable, Hashable {
    let timestamp: String
    let open_price: String
    let close_price: String
    let high_price: String
    let low_price: String
    let volume: String
    let turnover: String
}

struct AllTickBatchKLine: Decodable, Hashable {
    let code: String
    let kline_type: Int
    let kline_data: [AllTickKLinePoint]
}

private struct AllTickBatchKLineList: Decodable {
    let kline_list: [AllTickBatchKLine]
}

private struct AllTickEnvelope<T: Decodable>: Decodable {
    let ret: Int
    let msg: String
    let trace: String
    let data: T
}

enum AllTickError: Error, LocalizedError {
    case tokenMissing
    case invalidURL
    case encodingFailed
    case httpError(status: Int, body: String)
    case serviceError(code: Int, msg: String)
    case transportError(msg: String)

    var errorDescription: String? {
        switch self {
        case .tokenMissing: return "AllTick token 未配置（在设置→数据源中开启 AllTick fallback 并填写）"
        case .invalidURL: return "AllTick 接口 URL 生成失败"
        case .encodingFailed: return "AllTick 请求参数编码失败"
        case .httpError(let status, let body): return "AllTick HTTP \(status): \(body)"
        case .serviceError(let code, let msg): return "AllTick 业务错误 \(code): \(msg)"
        case .transportError(let msg): return "AllTick 传输错误: \(msg)"
        }
    }
}

struct AllTickSourceHealth: Hashable {
    enum State: String { case ok, degraded, failed, misconfigured, disabled }
    var state: State
    var detail: String
}

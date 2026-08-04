import Foundation

struct StockQuote: Identifiable {
    let code: String
    let name: String
    let price: Double
    let high: Double
    let low: Double
    let open: Double
    let prevClose: Double
    let volume: Int
    let amount: Double
    let changePct: Double
    let changeAmt: Double
    let speed: Double
    let amplitude: Double
    let volumeRatio: Double
    var trendPoints: [TrendPoint] = []

    var id: String { code }
}
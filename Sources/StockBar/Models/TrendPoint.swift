import Foundation

struct TrendPoint: Identifiable {
    let id = UUID()
    let time: Date
    let price: Double
    let avgPrice: Double
    let volume: Int
    let amount: Double
}
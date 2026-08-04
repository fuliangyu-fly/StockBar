import Foundation

struct IndexQuote: Identifiable {
    let id = UUID()
    let name: String
    let code: String
    let price: Double
    let changePct: Double
    let changeAmt: Double
    let amount: Double
}

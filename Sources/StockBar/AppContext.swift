import Foundation
import SwiftUI
import Combine
import ServiceManagement

/// Shared app state — polls stocks, manages quotes, switches display mode
final class AppContext: ObservableObject {
    static let shared = AppContext()

    let state = AppState()
    let poller = StockPoller()
    private var cancellable: AnyCancellable?

    init() {
        cancellable = state.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }
    }

    func startPolling() {
        print("[StockBar] 开始轮询...")
        DispatchQueue.main.async { [weak self] in
            self?.poller.start(appState: self?.state ?? AppState())
            self?.poller.refreshAllTrends(appState: self?.state ?? AppState())
        }
    }

    func selectStock(_ idx: Int) {
        DispatchQueue.main.async { [weak self] in
            self?.state.selectedIndex = idx
        }
    }

    func refreshQuotes() {
        DispatchQueue.main.async { [weak self] in
            self?.poller.refreshAllTrends(appState: self?.state ?? AppState())
        }
    }

    func refreshMarketAnalysis() {
        DispatchQueue.main.async { [weak self] in
            self?.poller.refreshAllTrends(appState: self?.state ?? AppState(), forceMarket: true)
        }
    }

    func pollTrend() {
        DispatchQueue.main.async { [weak self] in
            self?.poller.refreshAllTrends(appState: self?.state ?? AppState())
        }
    }

    func removeStock(at index: Int) {
        DispatchQueue.main.async { [weak self] in
            self?.state.removeStock(at: index)
        }
    }

    var dotImage: NSImage? {
        let quote = state.selectedQuote
        let color: NSColor
        if let pct = quote?.changePct {
            if pct > 0 { color = .systemRed }
            else if pct < 0 { color = .systemGreen }
            else { color = .systemGray }
        } else {
            color = .systemGray
        }
        let img = NSImage(size: NSSize(width: 14, height: 14), flipped: false) { rect in
            let path = NSBezierPath(ovalIn: rect.insetBy(dx: 3, dy: 3))
            color.setFill()
            path.fill()
            return true
        }
        img.isTemplate = false
        return img
    }

    var miniText: String {
        guard let quote = state.selectedQuote else { return "--" }
        let shortName = String(quote.name.prefix(2))
        let pct = String(format: "%+.1f%%", quote.changePct)
        return "\(shortName) \(pct)"
    }

    var launchAtLogin: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            do {
                if newValue {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                print("[StockBar] 开机启动设置失败: \(error)")
            }
        }
    }
}

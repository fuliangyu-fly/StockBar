import AppKit
import SwiftUI

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

let ctx = AppContext.shared

let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
item.button?.title = "SBv2"
item.button?.font = NSFont.systemFont(ofSize: 11)

class H: NSObject {
    let popover = NSPopover()
    private var settingsWindow: NSWindow?
    private var settingsWindowDelegate: WindowDelegate?
    private var analysisWindow: NSWindow?
    private var analysisWindowDelegate: WindowDelegate?
    private var localMonitor: Any?
    private var globalMonitor: Any?

    override init() {
        super.init()
        popover.behavior = .applicationDefined
    }

    @objc func click() {
        guard let button = item.button else { return }
        if popover.isShown {
            popover.performClose(nil)
            removeMonitors()
        } else {
            ctx.pollTrend()
            let v = MenuBarContentView(
                state: ctx.state,
                selectStock: { idx in ctx.selectStock(idx) },
                quit: { NSApplication.shared.terminate(nil) },
                openSettings: { [weak self] in self?.openSettings() },
                openAnalysis: { [weak self] in self?.openAnalysis() }
            )
            popover.contentViewController = NSHostingController(rootView: v)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            addMonitors()
        }
    }

    private func addMonitors() {
        removeMonitors()
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            if self?.popover.isShown == true,
               let popWin = self?.popover.contentViewController?.view.window,
               event.window != popWin {
                self?.popover.performClose(nil)
                self?.removeMonitors()
            }
            return event
        }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            DispatchQueue.main.async {
                if self?.popover.isShown == true {
                    self?.popover.performClose(nil)
                    self?.removeMonitors()
                }
            }
        }
    }

    private func removeMonitors() {
        if let m = localMonitor { NSEvent.removeMonitor(m); localMonitor = nil }
        if let m = globalMonitor { NSEvent.removeMonitor(m); globalMonitor = nil }
    }

    func openSettings() {
        if let w = settingsWindow {
            w.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let sv = SettingsView().environmentObject(ctx)
        let c = NSHostingController(rootView: AnyView(sv))
        let w = NSWindow(contentViewController: c)
        w.title = "StockBar 设置"
        w.styleMask = [.titled, .closable, .miniaturizable]
        w.setContentSize(NSSize(width: 420, height: 400))
        w.center()
        w.isReleasedWhenClosed = false
        let d = WindowDelegate(onClose: { [weak self] in self?.settingsWindow = nil; self?.settingsWindowDelegate = nil })
        settingsWindowDelegate = d
        w.delegate = d
        w.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow = w
    }

    func openAnalysis() {
        ctx.refreshQuotes()
        popover.performClose(nil)
        removeMonitors()
        if let w = analysisWindow {
            w.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let view = MarketAnalysisWindowView(
            state: ctx.state,
            refresh: { ctx.refreshMarketAnalysis() }
        )
        let controller = NSHostingController(rootView: view)
        let window = NSWindow(contentViewController: controller)
        window.title = "StockBar 大盘分析 v3"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.setContentSize(NSSize(width: 920, height: 680))
        window.minSize = NSSize(width: 760, height: 520)
        window.center()
        window.isReleasedWhenClosed = false
        let delegate = WindowDelegate(onClose: { [weak self] in
            self?.analysisWindow = nil
            self?.analysisWindowDelegate = nil
        })
        analysisWindowDelegate = delegate
        window.delegate = delegate
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        analysisWindow = window
    }
}

class WindowDelegate: NSObject, NSWindowDelegate {
    let onClose: () -> Void
    init(onClose: @escaping () -> Void) { self.onClose = onClose }
    func windowWillClose(_ notification: Notification) { onClose() }
}

let handler = H()
item.button?.target = handler
item.button?.action = #selector(H.click)
_ = handler

ctx.startPolling()

_ = NotificationCenter.default.addObserver(
    forName: NSNotification.Name("StockBar.quotesUpdated"),
    object: nil, queue: .main
) { _ in
    print("[SBv2] quotes=\(ctx.state.quotes.count) indexes=\(ctx.state.indexes.count)")
    guard let btn = item.button else { return }
    switch ctx.state.config.displayMode {
    case .dot: btn.image = ctx.dotImage; btn.title = ""
    case .text: btn.image = nil; btn.title = ctx.miniText; btn.font = NSFont.systemFont(ofSize: 11)
    }
}

// Boss key: Ctrl+Shift+H (requires Accessibility permission)
_ = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { event in
    if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == [.control, .shift],
       event.keyCode == 4 {
        DispatchQueue.main.async { item.isVisible.toggle() }
    }
}

print("[SBv2] ready")
app.run()

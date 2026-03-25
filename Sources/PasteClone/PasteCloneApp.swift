import SwiftUI
import AppKit

@main
struct PasteCloneApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var clipboardManager = ClipboardManager.shared
    @StateObject private var settingsManager = SettingsManager.shared

    var body: some Scene {
        Settings {
            SettingsView()
                .environmentObject(clipboardManager)
                .environmentObject(settingsManager)
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var panel: FloatingPanel?
    var localHotkeyMonitor: Any?
    var globalHotkeyMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide dock icon - menu bar only app
        NSApp.setActivationPolicy(.accessory)

        setupStatusItem()
        setupPanel()
        setupGlobalHotkey()

        // Start clipboard monitoring
        ClipboardManager.shared.startMonitoring()
    }

    func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            let image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "PasteClone")
            image?.isTemplate = true
            button.image = image
            button.target = self
            button.action = #selector(handleStatusItemClick(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }

    @objc func handleStatusItemClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePanel()
        }
    }

    func showContextMenu() {
        let menu = NSMenu()

        let openItem = NSMenuItem(title: "打开剪贴板历史  ⇧⌘V", action: #selector(togglePanel), keyEquivalent: "")
        openItem.target = self
        menu.addItem(openItem)

        menu.addItem(NSMenuItem.separator())

        let pauseTitle = ClipboardManager.shared.isPaused ? "恢复监控" : "暂停监控"
        let pauseItem = NSMenuItem(title: pauseTitle, action: #selector(togglePause), keyEquivalent: "")
        pauseItem.target = self
        menu.addItem(pauseItem)

        menu.addItem(NSMenuItem.separator())

        let historyCount = ClipboardManager.shared.clipboardHistory.count
        let infoItem = NSMenuItem(title: "历史记录: \(historyCount) 项", action: nil, keyEquivalent: "")
        infoItem.isEnabled = false
        menu.addItem(infoItem)

        menu.addItem(NSMenuItem.separator())

        let clearItem = NSMenuItem(title: "清空历史", action: #selector(clearHistory), keyEquivalent: "")
        clearItem.target = self
        menu.addItem(clearItem)

        menu.addItem(NSMenuItem.separator())

        let settingsItem = NSMenuItem(title: "设置...", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "退出 PasteClone", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        // Reset menu so left click works again
        DispatchQueue.main.async { [weak self] in
            self?.statusItem?.menu = nil
        }
    }

    func setupPanel() {
        panel = FloatingPanel()
    }

    func setupGlobalHotkey() {
        // Global monitor for when app is not focused
        globalHotkeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            // Shift+Command+V (keyCode 9 = V)
            if event.modifierFlags.contains([.shift, .command]) && event.keyCode == 9 {
                DispatchQueue.main.async {
                    self?.togglePanel()
                }
            }
        }

        // Local monitor for when app is focused
        localHotkeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.modifierFlags.contains([.shift, .command]) && event.keyCode == 9 {
                DispatchQueue.main.async {
                    self?.togglePanel()
                }
                return nil
            }
            return event
        }
    }

    @objc func togglePanel() {
        if let panel = panel {
            if panel.isVisible {
                panel.hidePanel()
            } else {
                panel.showPanel()
            }
        }
    }

    @objc func togglePause() {
        ClipboardManager.shared.isPaused.toggle()
        updateStatusIcon()
    }

    func updateStatusIcon() {
        if let button = statusItem?.button {
            let symbolName = ClipboardManager.shared.isPaused ? "pause.circle" : "doc.on.clipboard"
            let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "PasteClone")
            image?.isTemplate = true
            button.image = image
        }
    }

    @objc func clearHistory() {
        let alert = NSAlert()
        alert.messageText = "清空剪贴板历史"
        alert.informativeText = "确定要清空所有剪贴板历史记录吗？此操作不可撤销。"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "清空")
        alert.addButton(withTitle: "取消")
        if alert.runModal() == .alertFirstButtonReturn {
            ClipboardManager.shared.clearHistory()
        }
    }

    @objc func openSettings() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        // Try to find existing settings window
        for window in NSApp.windows {
            if window.title.contains("Settings") || window.title.contains("设置") || window.identifier?.rawValue == "com_apple_SwiftUI_Settings_window" {
                window.makeKeyAndOrderFront(nil)
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    NSApp.setActivationPolicy(.accessory)
                }
                return
            }
        }

        // Fallback: use sendAction
        if #available(macOS 14.0, *) {
            NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        } else {
            NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
        }
    }

    @objc func quitApp() {
        ClipboardManager.shared.stopMonitoring()
        NSApp.terminate(nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        ClipboardManager.shared.stopMonitoring()
        if let monitor = globalHotkeyMonitor {
            NSEvent.removeMonitor(monitor)
        }
        if let monitor = localHotkeyMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }
}

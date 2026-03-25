import SwiftUI
import AppKit

class FloatingPanel: NSPanel {
    private var hostingView: NSHostingView<MainContentView>?
    private var clickOutsideMonitor: Any?

    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 900, height: 360),
            styleMask: [.nonactivatingPanel, .titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        self.isFloatingPanel = true
        self.level = .floating
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        self.titleVisibility = .hidden
        self.titlebarAppearsTransparent = true
        self.isMovableByWindowBackground = true
        self.backgroundColor = .clear
        self.hasShadow = true
        self.isOpaque = false
        self.animationBehavior = .utilityWindow

        // Set size constraints
        self.minSize = NSSize(width: 600, height: 250)
        self.maxSize = NSSize(width: 1600, height: 600)

        let contentView = MainContentView()
        let hostingView = NSHostingView(rootView: contentView)
        hostingView.frame = self.contentView?.bounds ?? .zero
        hostingView.autoresizingMask = [.width, .height]
        self.contentView = hostingView
        self.hostingView = hostingView
    }

    func showPanel() {
        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.visibleFrame
        let panelWidth = min(self.frame.width, screenFrame.width - 40)
        let panelHeight = self.frame.height
        let x = screenFrame.origin.x + (screenFrame.width - panelWidth) / 2
        let finalY = screenFrame.origin.y
        let startY = finalY - panelHeight

        // Start off-screen
        self.setFrame(NSRect(x: x, y: startY, width: panelWidth, height: panelHeight), display: false)
        self.alphaValue = 0

        self.makeKeyAndOrderFront(nil)
        self.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)

        // Animate slide up with fade
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.25
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            self.animator().setFrame(NSRect(x: x, y: finalY, width: panelWidth, height: panelHeight), display: true)
            self.animator().alphaValue = 1.0
        }

        // Monitor clicks outside
        startClickOutsideMonitor()
    }

    func hidePanel() {
        stopClickOutsideMonitor()

        let currentFrame = self.frame
        var targetFrame = currentFrame
        targetFrame.origin.y -= currentFrame.height

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.2
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            self.animator().setFrame(targetFrame, display: true)
            self.animator().alphaValue = 0
        }, completionHandler: {
            self.orderOut(nil)
            self.setFrame(currentFrame, display: false)
            self.alphaValue = 1.0
        })
    }

    private func startClickOutsideMonitor() {
        clickOutsideMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self = self, self.isVisible else { return }
            // If click is outside our panel, hide it
            if !self.frame.contains(NSEvent.mouseLocation) {
                DispatchQueue.main.async {
                    self.hidePanel()
                }
            }
        }
    }

    private func stopClickOutsideMonitor() {
        if let monitor = clickOutsideMonitor {
            NSEvent.removeMonitor(monitor)
            clickOutsideMonitor = nil
        }
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func cancelOperation(_ sender: Any?) {
        hidePanel()
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { // Escape
            hidePanel()
            return
        }

        // Quick paste with Cmd+number
        if event.modifierFlags.contains(.command) {
            if let number = Int(event.characters ?? ""), number >= 1 && number <= 9 {
                let index = number - 1
                let items = ClipboardManager.shared.filteredHistory
                if index < items.count {
                    let item = items[index]
                    item.copyToClipboard()
                    hidePanel()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        simulatePaste()
                    }
                }
                return
            }
        }

        super.keyDown(with: event)
    }
}

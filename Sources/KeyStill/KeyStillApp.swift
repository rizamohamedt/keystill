import SwiftUI

@main
struct KeyStillApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    var body: some Scene {
        Settings { EmptyView() }
    }
}

private final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

/// Hover must work even when the user is focused on a different application.
private final class PanelHost: NSHostingView<Controls> {
    private var tracking: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let region = NSTrackingArea(rect: .zero, options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect],
                                    owner: self, userInfo: nil)
        tracking = region
        addTrackingArea(region)
    }

    override func mouseEntered(with event: NSEvent) {
        if event.trackingArea === tracking { rootView.session.hovering = true }
        super.mouseEntered(with: event)
    }

    override func mouseExited(with event: NSEvent) {
        if event.trackingArea === tracking { rootView.session.hovering = false }
        super.mouseExited(with: event)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let session = CleaningSession()
    private var item: NSStatusItem!
    private var panel: FloatingPanel!
    private var anchor = UserDefaults.standard.integer(forKey: "anchor")
    private var dragOffset: CGPoint?
    private var currentDisplay: NSScreen?
    private var lastPhase: CleaningSession.Phase?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.target = self
            button.action = #selector(toggle)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
            button.imagePosition = .imageLeading
        }
        panel = FloatingPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                              backing: .buffered, defer: false)
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.acceptsMouseMovedEvents = true
        panel.hasShadow = true
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.level = .statusBar
        panel.title = "KeyStill"
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]
        panel.isReleasedWhenClosed = false
        let host = PanelHost(rootView: Controls(
            session: session,
            move: { [weak self] in self?.drag() },
            snap: { [weak self] in self?.snap() }
        ))
        host.sizingOptions = []
        panel.contentView = host
        session.onChange = { [weak self] in self?.update() }
        session.onDismiss = { [weak self] in self?.hide() }
        session.announce = { [weak self] text in
            guard let panel = self?.panel else { return }
            NSAccessibility.post(element: panel, notification: .announcementRequested,
                                 userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
        }
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification,
                     NSWorkspace.sessionDidResignActiveNotification] {
            workspace.addObserver(self, selector: #selector(suspend), name: name, object: nil)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(displaysChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        update()
        show()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        show()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) { session.shutdown() }

    @objc private func suspend() {
        session.shutdown()
        hide()
    }

    @objc private func displaysChanged() {
        if let screen = currentDisplay, NSScreen.screens.contains(screen) {
            place(on: screen)
        } else if let screen = NSScreen.main {
            place(on: screen)
        }
    }

    @objc private func toggle() {
        if let event = NSApp.currentEvent,
           event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            showMenu()
        } else if session.visible && !session.blocking {
            session.dismiss()
        } else {
            show()
        }
    }

    private func showMenu() {
        let menu = NSMenu()
        let main = menu.addItem(withTitle: session.blocking ? "Stop Cleaning" : "Show KeyStill",
                                action: #selector(showOrStop), keyEquivalent: "")
        main.target = self
        menu.addItem(.separator())
        let options = menu.addItem(withTitle: "Position", action: nil, keyEquivalent: "")
        let positions = NSMenu()
        for (index, title) in ["Top Left", "Top Center", "Top Right"].enumerated() {
            let choice = positions.addItem(withTitle: title, action: #selector(position(_:)), keyEquivalent: "")
            choice.tag = index - 1
            choice.state = choice.tag == anchor ? .on : .off
            choice.target = self
        }
        options.submenu = positions
        menu.addItem(withTitle: "About KeyStill", action: #selector(about), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Quit KeyStill", action: #selector(NSApplication.terminate(_:)),
                     keyEquivalent: "q").target = NSApp
        item.menu = menu
        item.button?.performClick(nil)
        item.menu = nil
    }

    @objc private func showOrStop() {
        if session.blocking { session.finish() } else { show() }
    }

    @objc private func position(_ sender: NSMenuItem) {
        saveAnchor(sender.tag)
        show()
    }

    @objc private func about() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [
            .credits: NSAttributedString(string: "Clean your keyboard. Avoid Touch ID and the power key.\n\nMouse and trackpad input stays active.")
        ])
    }

    private func update() {
        let active = session.blocking
        let title = active ? "KeyStill, \(session.secondsLeft) seconds remaining" : "KeyStill"
        item.button?.title = active ? " \(session.countdown)" : ""
        item.button?.setAccessibilityLabel(title)
        item.button?.toolTip = title + " · Click for controls, right-click for options"
        guard session.phase != lastPhase else { return }
        lastPhase = session.phase
        let image = NSImage(systemSymbolName: active ? "lock.fill" : "keyboard", accessibilityDescription: title)
        image?.isTemplate = true
        item.button?.image = image
        if let screen = currentDisplay { place(on: screen) }
    }

    private func show() {
        guard panel != nil, let screen = pointerDisplay ?? NSScreen.main else { return }
        place(on: screen)
        session.visible = true
        panel.makeKeyAndOrderFront(nil)
    }

    private func hide() {
        session.visible = false
        session.hovering = false
        panel.orderOut(nil)
    }

    private var pointerDisplay: NSScreen? {
        let point = NSEvent.mouseLocation
        return NSScreen.screens.first { $0.frame.contains(point) }
    }

    private func drag() {
        let point = NSEvent.mouseLocation
        if dragOffset == nil {
            dragOffset = CGPoint(x: point.x - panel.frame.minX, y: point.y - panel.frame.minY)
        }
        guard let delta = dragOffset else { return }
        panel.setFrameOrigin(CGPoint(x: point.x - delta.x, y: point.y - delta.y))
    }

    private func snap() {
        dragOffset = nil
        guard let screen = pointerDisplay ?? NSScreen.main else { return }
        let f = screen.visibleFrame
        let x = (NSEvent.mouseLocation.x - f.midX) / f.width
        saveAnchor(x < -0.25 ? -1 : x > 0.25 ? 1 : 0)
        place(on: screen, animated: true)
    }

    private func saveAnchor(_ value: Int) {
        anchor = value
        UserDefaults.standard.set(value, forKey: "anchor")
    }

    private func place(on screen: NSScreen, animated: Bool = false) {
        currentDisplay = screen
        let size: CGSize = switch session.phase {
        case .permission, .issue: CGSize(width: 352, height: 240)
        case .restored: CGSize(width: 270, height: 108)
        case .ready, .blocking: CGSize(width: 340, height: 108)
        }
        let f = screen.visibleFrame
        let x = f.midX - size.width / 2 + CGFloat(anchor) * ((f.width - size.width) / 2 - 10)
        let top = min(f.maxY, screen.frame.maxY - screen.safeAreaInsets.top)
        let frame = CGRect(x: x.rounded(), y: top - size.height - 3, width: size.width, height: size.height)
        panel.setFrame(frame, display: true, animate: animated && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
    }
}

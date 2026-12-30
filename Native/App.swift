import AppKit
import SwiftUI

@main
final class CampusApp: NSObject, NSApplicationDelegate {
    private let model = Connection()
    private let popover = NSPopover()
    private lazy var item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    static func main() {
        let app = NSApplication.shared
        let delegate = CampusApp()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let id = Bundle.main.bundleIdentifier,
           let existing = NSRunningApplication.runningApplications(withBundleIdentifier: id).first(where: {
               $0.processIdentifier != ProcessInfo.processInfo.processIdentifier
           }) {
            existing.activate(options: [.activateAllWindows])
            NSApp.terminate(nil)
            return
        }
        installShortcuts()
        item.button?.target = self
        item.button?.action = #selector(toggle)
        popover.behavior = .transient
        let host = NSHostingController(rootView: Panel(model: model))
        host.sizingOptions = [.preferredContentSize, .intrinsicContentSize]
        popover.contentViewController = host
        model.statusChanged = { [weak self] in self?.drawStatus($0) }
        model.start()
        drawStatus(model.phase)
        if !model.quiet || !model.notice.isEmpty { show() }
    }

    private func installShortcuts() {
        let menu = NSMenu()
        let application = menu.addItem(withTitle: "JLU Campus", action: nil, keyEquivalent: "")
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "退出吉大校园网", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        application.submenu = appMenu
        let edit = menu.addItem(withTitle: "编辑", action: nil, keyEquivalent: "")
        let actions = NSMenu(title: "编辑")
        for (name, action, key) in [("剪切","cut:","x"), ("复制","copy:","c"),
                                    ("粘贴","paste:","v"), ("全选","selectAll:","a"),
                                    ("撤销","undo:","z")] {
            actions.addItem(withTitle: name, action: Selector(action), keyEquivalent: key)
        }
        edit.submenu = actions
        NSApp.mainMenu = menu
    }

    private func drawStatus(_ phase: Phase) {
        let image = NSImage(size: NSSize(width: 20, height: 20), flipped: true) { _ in
            NSColor.black.set()
            let roof = NSBezierPath()
            roof.move(to: NSPoint(x: 2, y: 7))
            roof.line(to: NSPoint(x: 10, y: 3))
            roof.line(to: NSPoint(x: 18, y: 7))
            roof.close()
            roof.lineJoinStyle = .round
            roof.lineWidth = 1.6
            roof.stroke()
            roof.fill()
            func bar(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
                NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h),
                             xRadius: 1, yRadius: 1).fill()
            }
            if phase == .online || phase == .offline {
                for x in [3, 7, 11, 15] { bar(CGFloat(x), 9, 2, 5.5) }
            } else {
                for x in [4, 9, 14] { bar(CGFloat(x), 10.5, 2.3, 2.3) }
            }
            bar(1.5, 15.5, 17, 2)
            if phase == .offline {
                let slash = NSBezierPath()
                slash.move(to: NSPoint(x: 2.5, y: 2.5))
                slash.line(to: NSPoint(x: 17.5, y: 17.5))
                slash.lineCapStyle = .round
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current?.compositingOperation = .clear
                slash.lineWidth = 4
                slash.stroke()
                NSGraphicsContext.restoreGraphicsState()
                slash.lineWidth = 1.7
                slash.stroke()
            }
            return true
        }
        image.isTemplate = true
        item.button?.image = image
        item.button?.toolTip = "吉大校园网 · " + phase.rawValue
        item.button?.setAccessibilityLabel("吉大校园网，" + phase.rawValue)
    }

    @objc private func toggle() {
        if popover.isShown { popover.performClose(nil) } else { show() }
    }

    private func show() {
        guard let button = item.button else { return }
        model.refresh()
        bringForward()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        show()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        model.stop()
        powerEnd()
    }
}

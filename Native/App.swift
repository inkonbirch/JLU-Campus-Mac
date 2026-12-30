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
        // The 22 pt portico matches the v1.2 template in TrayMark.hpp.
        // Cut out the attic window so the menu bar itself shows through.
        let image = NSImage(size: NSSize(width: 22, height: 22), flipped: true) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.saveGState()
            defer { ctx.restoreGState() }
            ctx.setFillColor(NSColor.black.cgColor)
            ctx.beginPath()
            ctx.move(to: CGPoint(x: 2.4, y: 7.15))
            ctx.addLine(to: CGPoint(x: 10.25, y: 3.12))
            ctx.addQuadCurve(to: CGPoint(x: 11.75, y: 3.12), control: CGPoint(x: 11, y: 2.73))
            ctx.addLine(to: CGPoint(x: 19.6, y: 7.15))
            ctx.addCurve(to: CGPoint(x: 19.15, y: 8.95),
                         control1: CGPoint(x: 20.56, y: 7.67), control2: CGPoint(x: 20.2, y: 8.95))
            ctx.addLine(to: CGPoint(x: 2.85, y: 8.95))
            ctx.addCurve(to: CGPoint(x: 2.4, y: 7.15),
                         control1: CGPoint(x: 1.8, y: 8.95), control2: CGPoint(x: 1.44, y: 7.67))
            ctx.closePath()
            ctx.addEllipse(in: CGRect(x: 9.94, y: 5.29, width: 2.12, height: 2.12))
            ctx.fillPath(using: .evenOdd)
            func bar(_ frame: CGRect, radius: CGFloat) {
                ctx.addPath(CGPath(roundedRect: frame, cornerWidth: radius, cornerHeight: radius, transform: nil))
                ctx.fillPath()
            }
            if phase == .online || phase == .offline {
                for x: CGFloat in [4, 8, 12, 16] {
                    bar(CGRect(x: x, y: 10.1, width: 2, height: 5.95), radius: 0.72)
                }
            } else {
                for x: CGFloat in [6, 11, 16] {
                    ctx.fillEllipse(in: CGRect(x: x - 1.32, y: 11.68, width: 2.64, height: 2.64))
                }
            }
            bar(CGRect(x: 2, y: 17.15, width: 18, height: 1.95), radius: 0.97)
            if phase == .offline {
                let stroke = [CGPoint(x: 3, y: 3), CGPoint(x: 19, y: 19)]
                ctx.setStrokeColor(NSColor.black.cgColor)
                ctx.setLineCap(.round)
                ctx.setBlendMode(.clear)
                ctx.setLineWidth(4.15)
                ctx.strokeLineSegments(between: stroke)
                ctx.setBlendMode(.normal)
                ctx.setLineWidth(1.8)
                ctx.strokeLineSegments(between: stroke)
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

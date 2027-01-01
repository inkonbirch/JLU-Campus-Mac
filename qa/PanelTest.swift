import SwiftUI
import AppKit

private let route = Notification.Name("PanelTest.navigate")

struct Measurement: View {
    let title: String
    static var last = ""
    static var content = ""
    static var origin = CGPoint.zero
    var body: some View {
        GeometryReader { geo in
            Color.clear
                .onAppear { update(geo.frame(in: .global).origin) }
                .onChange(of: geo.frame(in: .global).origin) { update($0) }
                .onChange(of: title) { newTitle in Self.last = newTitle; Self.origin = geo.frame(in: .global).origin }
        }
    }
    func update(_ point: CGPoint) {
        Self.origin = point
        Self.last = title
    }
}

private class TestBackdrop: NSView {
    override func draw(_ dirtyRect: NSRect) {
        NSGradient(colors: [
            NSColor(srgbRed: 0.09, green: 0.26, blue: 0.55, alpha: 1),
            NSColor(srgbRed: 0.24, green: 0.68, blue: 0.72, alpha: 1),
            NSColor(srgbRed: 0.91, green: 0.79, blue: 0.63, alpha: 1)
        ])?.draw(in: bounds, angle: 35)
    }
}

@main
struct Check {
    @MainActor static func main() {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.accessory)
        NSApp.appearance = NSAppearance(named: CommandLine.arguments.contains("dark") ? .darkAqua : .aqua)
        NSApp.finishLaunching()
        if let icon = NSImage(contentsOfFile: "Campus.icns") { NSApp.applicationIconImage = icon }
        let screen = NSScreen.main!.visibleFrame
        let window = NSWindow(contentRect: NSRect(x: screen.midX - 40, y: screen.maxY - 45, width: 80, height: 30),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        let backdrop = NSWindow(contentRect: screen, styleMask: [.borderless], backing: .buffered, defer: false)
        backdrop.contentView = TestBackdrop(frame: NSRect(origin: .zero, size: screen.size))
        backdrop.orderFrontRegardless()
        window.backgroundColor = .clear
        window.isOpaque = false
        window.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
        print("Reduce transparency:", NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency)
        powerStart(nil) { _, _ in }
        defer { powerEnd() }
        let model = Connection()
        model.account = "test"
        model.ip = "192.0.2.1"
        var failures = 0
        var oldShift = false
        func tick(_ n: Double) { RunLoop.current.run(until: Date(timeIntervalSinceNow: n)) }
        @MainActor func exercise<V: View>(_ view: V, old: Bool, rounds: Int, scenario: String) {
            let host = NSHostingController(rootView: view)
            host.sizingOptions = [.preferredContentSize, .intrinsicContentSize]
            let popover = NSPopover()
            popover.behavior = .transient
            popover.contentViewController = host
            let anchor = window.contentView!
            popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .minY)
            tick(0.65)
            guard popover.isShown, let panel = host.view.window, Measurement.last == "吉大校园网" else {
                print("FAIL: no visible popover or title", Measurement.last)
                failures += 1
                return
            }
            let initial = panel.frame
            let message = model.notice
            let origin = Measurement.origin
            let version = old ? "before" : "after"
            print(version, scenario, "home", initial, "title", origin)
            func capture(_ page: String) {
                guard !old, scenario.contains("online"), !scenario.contains("notice") else { return }
                let task = Process()
                task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
                let rect = panel.frame.insetBy(dx: -13, dy: -13)
                let crop = "\(Int(rect.minX)),\(Int(NSScreen.main!.frame.maxY - rect.maxY)),\(Int(rect.width)),\(Int(rect.height))"
                guard backdrop.frame.contains(rect), panel.isVisible else { return }
                task.arguments = ["-x", "-R", crop, "panels/\(scenario)-\(page).png"]
                if (try? task.run()) != nil { task.waitUntilExit() }
            }
            capture("home")
            var movement = false
            var samples = 0
            for i in 0..<(rounds * 2) {
                let entering = i % 2 == 0
                let target = entering ? "settings" : (i % 4 == 1 ? "back" : "done")
                NotificationCenter.default.post(name: route, object: target)
                for _ in 0..<12 {
                    tick(0.019)
                    samples += 1
                    if initial != panel.frame || Measurement.origin != origin {
                        if !movement { print("first change", version, scenario, target, panel.frame, Measurement.origin) }
                        movement = true
                    }
                    if message != model.notice { print("unexpected notice change"); exit(2) }
                }
                let expected = entering ? "偏好设置" : "吉大校园网"
                if !popover.isShown || Measurement.last != expected || Measurement.content != expected {
                    print("FAIL: navigation", target, Measurement.last, Measurement.content)
                    failures += 1
                }
                if i == 0 { capture("settings") }
                if i < 2 { print(version, scenario, target, Measurement.last, Measurement.content, panel.frame, "title", Measurement.origin) }
            }
            print(version, scenario, "transitions", rounds * 2, "samples", samples, "movement", movement)
            if old { oldShift = oldShift || movement }
            else if movement { failures += 1 }
            popover.close()
            tick(0.3)
        }
        let args = CommandLine.arguments
        let previous = args.contains("old")
        model.phase = args.contains("online") ? .online : .offline
        if args.contains("notice") {
            model.notice = "测试提示。请查看当前网络设置，确认有线网络或 Wi-Fi 连接正常后再重试。"
        }
        let scenario = args.dropFirst().joined(separator: "-")
        if previous {
            exercise(PreviousPanel(model: model), old: true, rounds: 1, scenario: scenario)
        } else {
            exercise(Panel(model: model), old: false, rounds: 5, scenario: scenario)
        }
        if (previous && !oldShift) || failures != 0 { exit(1) }
    }
}

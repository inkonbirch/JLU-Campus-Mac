import SwiftUI
import AppKit

private let accent = Color(red: 0.12, green: 0.40, blue: 0.88)

// NSPopover supplies the system material. Keep just one layer of blur.
private struct CardSurface: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var scheme
    @Environment(\.displayScale) private var scale

    private var fill: Color {
        if reduceTransparency { return Color(nsColor: .textBackgroundColor) }
        if contrast == .increased { return Color(nsColor: .controlBackgroundColor).opacity(0.65) }
        return scheme == .dark ? Color.white.opacity(0.075) : Color(nsColor: .controlBackgroundColor).opacity(0.24)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        let strong = contrast == .increased
        shape.fill(fill)
            .overlay(shape.strokeBorder(Color(nsColor: .separatorColor).opacity(strong ? 1 : 0.5),
                                        lineWidth: strong ? 1 : 1 / max(1, scale)))
            .allowsHitTesting(false)
    }
}

extension View {
    func card() -> some View {
        self.padding(.horizontal, 13).background(CardSurface())
    }
}

struct Panel: View {
    @ObservedObject var model: Connection
    enum Page: String {
        case home = "吉大校园网"
        case settings = "偏好设置"
        case about = "关于"
        case adapter = "网卡地址"
        case help = "首次使用帮助"
    }
    @State private var page = Page.home
    @State private var previous = Page.home
    @State private var visible = false
    @State private var copied = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 15) {
            HStack(spacing: 8) {
                if page != .home {
                    Button { go(previous) } label: { Image(systemName: "chevron.left").frame(width: 28, height: 28).contentShape(Rectangle()) }
                        .help("返回").accessibilityLabel("返回")
                } else {
                    Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 28, height: 28)
                }
                Text(page.rawValue).font(.system(size: 15, weight: .semibold))
                    .lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                if page != .home {
                    if page != .adapter {
                        Button("完成") { go(.home) }.foregroundStyle(.tint)
                    }
                } else {
                    Button { go(.settings) } label: {
                        Image(systemName: "gearshape").font(.system(size: 16))
                            .frame(width: 28, height: 28).contentShape(Rectangle())
                    }.accessibilityLabel("设置").help("设置").keyboardShortcut(",", modifiers: .command)
                }
            }.buttonStyle(.plain).frame(height: 28)
            switch page {
            case .home, .settings: primaryPage
            case .about: AboutPanel()
            case .adapter: AdapterPanel(model: model) { go(previous) }
            case .help: HelpPanel()
            }
            if page == .home || page == .settings {
                if !model.notice.isEmpty {
                    HStack(alignment: .top, spacing: 7) {
                        Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.orange)
                        Text(model.notice).font(.callout).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Button { model.notice = "" } label: { Image(systemName: "xmark") }
                            .buttonStyle(.plain).accessibilityLabel("关闭提示")
                    }.padding(10).background(.orange.opacity(0.09), in: RoundedRectangle(cornerRadius: 10))
                }
                Divider()
                HStack {
                    if page == .settings {
                        Button { go(.about) } label: {
                            Label("关于", systemImage: "info.circle").foregroundStyle(.tint)
                        }.buttonStyle(.plain)
                    } else {
                        Toggle("保持在线", isOn: $model.keep).toggleStyle(.switch).controlSize(.small)
                        if model.keep && model.plugged && !model.ac {
                            Text("等待接电").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Button { NSApp.terminate(nil) } label: {
                        Label("退出", systemImage: "power").foregroundStyle(.secondary)
                    }.buttonStyle(.plain).help("退出吉大校园网  ⌘Q")
                }.frame(height: 22)
            }
        }
        .tint(scheme == .dark ? .blue : accent)
        .padding(18).frame(width: 360).fixedSize(horizontal: false, vertical: true)
        .onReceive(NotificationCenter.default.publisher(for: NSPopover.didCloseNotification)) { _ in
            visible = false
            page = .home
            previous = .home
        }
    }

    // Keep the popover's preferred size independent of navigation. Only the
    // active view is mounted, so hidden password fields never receive focus.
    private var primaryPage: some View {
        ViewThatFits(in: .vertical) {
            primaryContent.fixedSize(horizontal: false, vertical: true)
            ScrollView(.vertical) { primaryContent }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: model.phase == .online ? 320 : 384, alignment: .top)
        .transition(.identity)
    }

    private var primaryContent: some View {
        VStack(spacing: page == .settings ? (model.phase == .online ? 10 : 18) : 15) {
            if page == .home { home } else { preferences }
        }
    }

    private func go(_ target: Page) {
        // The popover already refreshes when shown. Re-scan only when opening
        // the adapter picker, not during each settings round trip.
        if target == .adapter { model.refresh() }
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            visible = false
            previous = (target == .adapter || target == .about || target == .help) ? page : .home
            page = target
        }
    }

    @ViewBuilder private var home: some View {
        Banner(model: model)
        if model.phase == .online {
            VStack(spacing: 0) {
                detail("person", "账号", model.account)
                Divider()
                HStack {
                    detail("network", "校园网 IP", model.ip)
                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(model.ip, forType: .string)
                        copied = true
                        DispatchQueue.main.asyncAfter(deadline: .now()+1.5) { copied = false }
                    } label: { Image(systemName: copied ? "checkmark" : "doc.on.doc") }
                    .buttonStyle(.plain).help("复制 IP").accessibilityLabel("复制 IP 地址")
                }
                Divider()
                detail("cable.connector", "网卡", model.device)
            }.card()
        } else {
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    symbol("person")
                    TextField("校园网账号", text: $model.account)
                }.frame(height: 44)
                Divider()
                HStack(spacing: 10) {
                    symbol("lock")
                    if visible { TextField("密码", text: $model.password) }
                    else { SecureField("密码", text: $model.password) }
                    Button { visible.toggle() } label: {
                        Image(systemName: visible ? "eye.slash" : "eye").frame(width: 24, height: 24)
                    }.buttonStyle(.plain).foregroundStyle(.secondary)
                    .accessibilityLabel(visible ? "隐藏密码" : "显示密码")
                }.frame(height: 44)
                Divider()
                adapterRow
            }.textFieldStyle(.plain).font(.system(size: 14)).card()
                .onSubmit { visible = false; model.connect() }
                .disabled(model.phase != .offline)
            HStack {
                Toggle("记住密码", isOn: Binding(get: { model.remember }, set: model.setRemember))
                    .help("登录成功后保存到这台 Mac 的钥匙串")
                Spacer()
                Toggle("启动时自动连接", isOn: $model.autoLogin).disabled(!model.remember)
            }.toggleStyle(.checkbox).disabled(model.phase != .offline)
        }
        Button {
            visible = false
            if model.phase == .offline { model.connect() } else { model.stop() }
        } label: {
            HStack(spacing: 7) {
                if model.phase == .connecting || model.phase == .waiting {
                    ProgressView().controlSize(.small)
                }
                Text(action).font(.system(size: 14, weight: .semibold))
            }.frame(maxWidth: .infinity).frame(height: 42)
                .foregroundStyle(model.phase == .offline ? Color.white : Color.primary)
                .background(model.phase == .offline ? accent : Color.primary.opacity(0.065),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .contentShape(Rectangle())
        }.buttonStyle(.plain).disabled(model.phase == .stopping)
        if model.phase == .offline {
            Button { go(.help) } label: {
                Label("首次使用帮助", systemImage: "questionmark.circle")
                    .font(.callout).foregroundStyle(.tint)
            }.buttonStyle(.plain)
        }
    }

    private var action: String {
        switch model.phase {
        case .offline: return "连接校园网"
        case .online: return "断开连接"
        case .stopping: return "正在断开"
        default: return "取消连接"
        }
    }

    private func symbol(_ icon: String) -> some View {
        Image(systemName: icon).foregroundStyle(.secondary).frame(width: 18)
    }

    private func detail(_ icon: String, _ title: String, _ value: String) -> some View {
        HStack {
            symbol(icon)
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).lineLimit(1).truncationMode(.middle).monospacedDigit().textSelection(.enabled)
        }.frame(height: 41)
    }

    private func option(_ icon: String, _ name: String, _ binding: Binding<Bool>) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon).frame(width: 18).foregroundStyle(.tint)
            Text(name)
            Spacer()
            Toggle(name, isOn: binding).labelsHidden().toggleStyle(.switch).controlSize(.small)
        }.frame(height: 36)
    }

    @ViewBuilder private var preferences: some View {
        VStack(spacing: 0) {
            option("sunrise", "唤醒后自动重连", $model.reconnect)
            Divider()
            option("moon.zzz", "保持在线", $model.keep)
            Divider()
            option("powerplug", "仅接通电源时保持在线", $model.plugged).disabled(!model.keep)
        }.card()
        Text("保持在线可阻止空闲睡眠，仍可锁屏。合盖睡眠后，只有先前在线且网段匹配时才会自动重连。")
            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        VStack(spacing: 0) {
            option("power", model.launch == 2 ? "在系统设置中允许登录项" : "登录 Mac 时启动",
                   Binding(get: { model.launch == 1 }, set: model.setLaunch))
            Divider()
            option("menubar.rectangle", "只在菜单栏显示", Binding(get: { model.dockHidden }, set: model.setHidden))
            Divider()
            option("eye.slash", "启动时不展开面板", $model.quiet)
        }.card()
        adapterRow.card().disabled(model.phase != .offline)
    }

    private var adapterRow: some View {
        Button { go(.adapter) } label: {
            HStack(spacing: 9) {
                symbol("network")
                Text("网卡")
                Spacer()
                Text(model.manual.isEmpty ? "自动选择 · " + model.interfaceLabel(model.device)
                     : "手动选择 · " + String(model.manual.suffix(5)))
                    .font(.callout).foregroundStyle(.secondary).lineLimit(1)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }.frame(height: 39).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityHint("查看或更改登录使用的网卡地址")
    }
}

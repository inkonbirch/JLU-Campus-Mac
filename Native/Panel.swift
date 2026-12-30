import SwiftUI
import AppKit

private let accent = Color(red: 0.12, green: 0.40, blue: 0.88)

private extension View {
    func card() -> some View {
        self.padding(.horizontal, 13)
            .background(Color(nsColor: .textBackgroundColor).opacity(0.74),
                        in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 13).stroke(Color.primary.opacity(0.07)))
    }
}

struct Panel: View {
    @ObservedObject var model: Connection
    @State private var settings = false
    @State private var visible = false
    @State private var copied = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 15) {
            HStack(spacing: 8) {
                if settings {
                    Button { flip() } label: { Image(systemName: "chevron.left").frame(width: 24, height: 24) }
                        .help("返回").accessibilityLabel("返回")
                } else {
                    Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 28, height: 28)
                }
                Text(settings ? "偏好设置" : "吉大校园网").font(.system(size: 15, weight: .semibold))
                Spacer()
                if settings {
                    Button("完成") { flip() }.foregroundStyle(.tint)
                } else {
                    Button { flip() } label: {
                        Image(systemName: "gearshape").font(.system(size: 16))
                            .frame(width: 28, height: 28).contentShape(Rectangle())
                    }.accessibilityLabel("设置").help("设置").keyboardShortcut(",", modifiers: .command)
                }
            }.buttonStyle(.plain).frame(height: 28)
            if settings { preferences } else { home }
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
                if settings {
                    Text("JLU Campus  ·  2.0 预览版").font(.caption).foregroundStyle(.secondary)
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
        .tint(scheme == .dark ? .blue : accent)
        .padding(18).frame(width: 360).fixedSize(horizontal: false, vertical: true)
        .onReceive(NotificationCenter.default.publisher(for: NSPopover.didCloseNotification)) { _ in
            visible = false
            settings = false
        }
    }

    private func flip() {
        visible = false
        model.refresh()
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) { settings.toggle() }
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
        }.frame(height: 37)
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
        VStack(alignment: .leading, spacing: 5) {
            Text("网卡地址").font(.caption).foregroundStyle(.secondary)
            HStack {
                TextField("自动选择  ·  " + (model.device.isEmpty ? "等待网络" : model.device), text: $model.manual)
                    .textFieldStyle(.plain).font(.system(.body, design: .monospaced))
                if !model.adapters.isEmpty {
                    Menu {
                        ForEach(model.adapters, id: \.self) { entry in
                            Button(entry) { model.manual = String(entry.suffix(17)) }
                        }
                    } label: { Image(systemName: "chevron.down.circle") }
                    .menuStyle(.borderlessButton).fixedSize().help("选择登记网卡")
                }
                if !model.manual.isEmpty {
                    Button("恢复自动") { model.manual = "" }.buttonStyle(.borderless)
                }
            }.frame(height: 35).card().disabled(model.phase != .offline)
        }
    }
}

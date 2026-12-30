import SwiftUI
import AppKit

struct AdapterPanel: View {
    @ObservedObject var model: Connection
    let close: () -> Void
    @State private var draft = ""
    @State private var useDefault = true
    @State private var copied = false

    private var valid: Bool { useDefault || normalizedMAC(draft) != nil }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("当前网络")
                Spacer()
                Text(model.interfaceLabel(model.device)).foregroundStyle(.secondary)
                Button { model.refresh(); copied = false } label: { Image(systemName: "arrow.clockwise") }
                    .buttonStyle(.plain).help("重新检测网卡").accessibilityLabel("重新检测网卡")
            }.frame(height: 39)
            Divider()
            HStack {
                Text(model.detectedMAC.isEmpty ? "暂未检测到物理地址" : model.detectedMAC)
                    .font(.system(.body, design: .monospaced)).textSelection(.enabled)
                Spacer()
                if !model.detectedMAC.isEmpty {
                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(model.detectedMAC, forType: .string)
                        copied = true
                    } label: { Image(systemName: copied ? "checkmark" : "doc.on.doc") }
                        .buttonStyle(.plain).accessibilityLabel("复制当前网卡地址").help("复制当前网卡地址")
                }
            }.frame(height: 39)
        }.card()
        VStack(spacing: 0) {
            Toggle("自动使用当前网卡", isOn: $useDefault)
                .toggleStyle(.switch).controlSize(.small).frame(height: 41)
                .frame(maxWidth: .infinity, alignment: .leading)
            if !useDefault {
                Divider()
                Menu("从本机网卡中选择") {
                    ForEach(model.adapters, id: \.self) { raw in
                        if let adapter = Adapter(raw) {
                            Button(model.interfaceLabel(adapter.name) + "  ·  " + adapter.address) {
                                draft = adapter.address
                            }
                        }
                    }
                }.disabled(model.adapters.isEmpty).frame(height: 41)
                Divider()
                TextField("已登记的 MAC 地址", text: $draft)
                    .font(.system(.body, design: .monospaced)).textFieldStyle(.plain)
                    .frame(height: 39)
            }
        }.card()
        Text(valid || draft.isEmpty ? "默认自动识别。使用有线网络时，请核对实际使用的有线网卡与学校登记的地址。这里的选择只用于登录，不会变更学校的绑定记录。"
             : "请输入 12 位十六进制字符，可用冒号或短横线分隔。")
            .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        HStack {
            Button("取消", action: close).keyboardShortcut(.cancelAction)
            Spacer()
            Button("保存") {
                model.chooseMAC(useDefault ? "" : draft)
                close()
            }.keyboardShortcut(.defaultAction).disabled(!valid || model.phase != .offline)
        }
        .onAppear {
            draft = model.manual
            useDefault = draft.isEmpty
        }
    }
}

private struct ResourceLink: View {
    let title: String
    let address: String
    init(_ title: String, _ address: String) {
        self.title = title
        self.address = address
    }
    var body: some View {
        if let url = URL(string: address) {
            Link(destination: url) {
                HStack {
                    Text(title)
                    Spacer()
                    Image(systemName: "arrow.up.right").foregroundStyle(.secondary).font(.caption)
                }.frame(height: 37).contentShape(Rectangle())
            }.buttonStyle(.plain)
        }
    }
}

struct HelpPanel: View {
    @State private var copied = false
    private let phone = "0431-85166000"
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            step("person.crop.circle", "第一次接入校园网", "先在学校自助平台办理开户。已有账号、只换了客户端，通常可直接登录。")
            step("wifi", "使用 JLU.PC", "先连接 JLU.PC，再填写吉大邮箱用户名（不含 @ 及后缀）和密码。网卡默认自动选择。")
            step("cable.connector", "使用宿舍有线网络", "核对有线网卡的 MAC 地址，并按学校分配的信息配置 IP。更换转接器后如地址不同，请在学校平台变更绑定。")
        }
        VStack(spacing: 0) {
            ResourceLink("网络开户与变更 MAC", "https://ip.jlu.edu.cn/pay/")
            Divider()
            ResourceLink("吉大网络中心常见问题", "https://nic.jlu.edu.cn/info/1018/1785.htm")
            Divider()
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(phone, forType: .string)
                copied = true
            } label: {
                HStack {
                    Text("网络报修")
                    Spacer()
                    Text(phone).monospacedDigit()
                    Image(systemName: copied ? "checkmark" : "doc.on.doc").foregroundStyle(.secondary)
                }.frame(height: 39)
            }.buttonStyle(.plain).help("复制报修电话")
        }.card()
        Text("校内服务可能需要先连接校园网。请遵循学校的接入要求。")
            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }
    private func step(_ icon: String, _ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon).font(.headline).foregroundStyle(.tint)
            Text(text).font(.callout).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct AboutPanel: View {
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }
    var body: some View {
        VStack(spacing: 5) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 82, height: 82)
            Text("吉大校园网").font(.system(size: 19, weight: .semibold))
            Text("JLU Campus　·　版本 " + version).foregroundStyle(.secondary).font(.callout)
        }.padding(.vertical, 5)
        VStack(spacing: 9) {
            Label("特别鸣谢", systemImage: "heart").font(.callout).foregroundStyle(.tint)
            Text("Zx文  ·  小闹钟").font(.system(size: 17, weight: .semibold))
        }.frame(maxWidth: .infinity).frame(height: 91)
            .background(LinearGradient(colors: [.blue.opacity(0.11), .teal.opacity(0.10)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(.blue.opacity(0.10)))
        VStack(spacing: 0) {
            ResourceLink("GitHub 项目主页", "https://github.com/shawnmark325/JLU-Campus-Mac")
            Divider()
            ResourceLink("开源许可与致谢", "https://github.com/shawnmark325/JLU-Campus-Mac/tree/v2.0.0/Native#%E5%AE%9E%E7%8E%B0%E4%B8%8E%E6%9D%A5%E6%BA%90")
        }.card()
        Text("吉林大学校园网非官方客户端").font(.caption).foregroundStyle(.secondary)
    }
}

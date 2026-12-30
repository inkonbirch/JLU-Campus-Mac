import SwiftUI
import AppKit

struct Banner: View {
    @ObservedObject var model: Connection
    @Environment(\.colorScheme) var scheme
    private static let artwork: NSImage? = {
        guard let url = Bundle.main.url(forResource: "Dingxin", withExtension: "jpg") else { return nil }
        return NSImage(contentsOf: url)
    }()

    var body: some View {
        ZStack(alignment: .leading) {
            Color(red: 0.06, green: 0.32, blue: 0.78)
                .overlay {
                    if let art = Self.artwork {
                        Image(nsImage: art).resizable()
                            .saturation(model.phase == .online ? 1 : 0.75)
                            .opacity(scheme == .dark ? 0.80 : 1)
                            .accessibilityHidden(true)
                    }
                }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Circle().fill(model.phase == .online ? Color.mint : .white.opacity(0.78))
                        .frame(width: 6, height: 6)
                    Text("JLU  CAMPUS").tracking(1.6).font(.system(size: 10, weight: .semibold))
                }
                Text(model.phase.rawValue).font(.system(size: 26, weight: .semibold, design: .rounded))
                if model.phase == .online {
                    Text(model.since, style: .timer).monospacedDigit().font(.system(size: 13)).frame(width: 128, alignment: .leading)
                } else {
                    Text(subtitle).font(.system(size: 12)).foregroundStyle(.white.opacity(0.88))
                }
            }.foregroundStyle(.white).padding(.leading, 19)
        }
        .frame(height: 120).clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
    private var subtitle: String {
        switch model.phase {
        case .waiting: return "正在等校园网恢复"
        case .connecting: return "正在验证校园网账号"
        case .stopping: return "正在结束本次连接"
        default: return model.device.isEmpty ? "请先接入校园网" : "请输入校园网账号"
        }
    }
}

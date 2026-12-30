import SwiftUI

// Hand-drawn campus skyline. Coordinates are in points at the trailing edge.
struct Skyline: View {
    var body: some View {
        Canvas { ctx, size in
            ctx.translateBy(x: size.width - 184, y: size.height - 120)
            func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ opacity: Double) {
                ctx.fill(Path(CGRect(x: x, y: y, width: w, height: h)), with: .color(.white.opacity(opacity)))
            }
            func line(_ points: [CGPoint], _ opacity: Double, _ weight: CGFloat = 1) {
                var path = Path()
                path.addLines(points)
                ctx.stroke(path, with: .color(.white.opacity(opacity)),
                           style: StrokeStyle(lineWidth: weight, lineCap: .round, lineJoin: .round))
            }
            for (x, y, d, opacity) in [(132.0, 14.0, 33.0, 0.72), (120, 2, 57, 0.09), (107, -11, 83, 0.06)] {
                ctx.fill(Path(ellipseIn: CGRect(x: x,y: y,width: d,height: d)), with: .color(.white.opacity(opacity)))
            }
            for (x, y) in [(32,42), (52,34), (47,49)] {
                let a = CGFloat(x), b = CGFloat(y)
                line([CGPoint(x:a-4,y:b-2), CGPoint(x:a,y:b), CGPoint(x:a+4,y:b-3)],0.68,1.3)
            }
            for k in 0...1 {
                var hill = Path()
                let z = CGFloat(k*12)
                hill.move(to: CGPoint(x:-24,y:122))
                hill.addQuadCurve(to: CGPoint(x:92,y:76+z), control: CGPoint(x:18,y:55+z))
                hill.addQuadCurve(to: CGPoint(x:196,y:48+z), control: CGPoint(x:134,y:85+z))
                hill.addLine(to: CGPoint(x:196,y:122))
                hill.closeSubpath()
                ctx.fill(hill, with: .color(.white.opacity(0.09)))
            }
            // Colonnade, clock and two wings.
            for start: CGFloat in [15, 128] {
                box(start, 82, 53, 38, 0.12)
                box(start-2, 79, 57, 2, 0.51)
                box(start, 85, 53, 1, 0.52)
                for i in 0..<6 {
                    let x = start+4+CGFloat(i*8)
                    box(x, 89, 3.5, 7, 0.40)
                    box(x, 100, 3.5, 7, 0.38)
                }
            }
            box(68, 69, 60, 47, 0.13)
            line([.init(x:64,y:68), .init(x:98,y:51), .init(x:132,y:68), .init(x:64,y:68)],0.87,1.5)
            box(66, 71, 64, 2, 0.75)
            for i in 0..<6 {
                let x = CGFloat(70+i*10)
                box(x, 76, 5, 32, 0.65)
                box(x-1, 75, 7, 2, 0.78)
                box(x-1, 107, 7, 2, 0.78)
            }
            ctx.stroke(Path(ellipseIn: CGRect(x:94,y:57,width:8,height:8)), with:.color(.white.opacity(0.9)),lineWidth:1)
            line([.init(x:98,y:59), .init(x:98,y:61), .init(x:100,y:62)],0.94)
            for i in 0...2 { box(CGFloat(66-3*i),CGFloat(111+3*i),CGFloat(64+6*i),2,0.68) }
            box(6, 111, 56, 1, 0.6)
            box(134, 111, 60, 1, 0.6)
        }
        .accessibilityHidden(true)
    }
}

struct Banner: View {
    @ObservedObject var model: Connection
    @Environment(\.colorScheme) var scheme
    private var colors: [Color] {
        let deep = scheme == .dark
        let start = Color(red: 0.09, green: deep ? 0.19 : 0.32, blue: deep ? 0.48 : 0.78)
        let finish = model.phase == .online
            ? Color(red: 0.04, green: 0.70, blue: 0.65)
            : Color(red: 0.29, green: 0.68, blue: 0.99)
        return [start, finish]
    }
    var body: some View {
        ZStack(alignment: .leading) {
            LinearGradient(colors: colors, startPoint: .bottomLeading, endPoint: .topTrailing)
            Skyline()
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
        default: return model.device.isEmpty ? "请先接入校园网" : "当前网卡  ·  " + model.device
        }
    }
}

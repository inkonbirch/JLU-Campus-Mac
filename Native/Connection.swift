import Foundation
#if canImport(SystemConfiguration)
import SystemConfiguration
#endif
import Combine

// All model changes are delivered on the main queue. The worker retains
// this handle until campusRun has returned, including during cancellation.
private final class Worker: @unchecked Sendable {
    let handle: OpaquePointer
    let route: String
    let onIP: (Worker, String) -> Void
    init?(_ user: String, _ pass: String, _ mac: String, _ route: String,
          online: @escaping (Worker, String) -> Void) {
        guard let session = campusCreate(user, pass, mac) else { return nil }
        self.handle = session
        self.route = route
        self.onIP = online
    }
    deinit { campusFree(handle) }
    func run() -> Int32 {
        campusRun(handle, Unmanaged.passUnretained(self).toOpaque()) { context, ip in
            guard let context, let ip else { return }
            let worker = Unmanaged<Worker>.fromOpaque(context).takeUnretainedValue()
            let address = String(cString: ip)
            DispatchQueue.main.async { worker.onIP(worker, address) }
        }
    }
}

enum Phase: String {
    case offline = "未连接"
    case waiting = "等待网络"
    case connecting = "正在连接"
    case online = "已连接"
    case stopping = "正在断开"
}

final class Connection: ObservableObject {
    private let prefs = UserDefaults.standard
    private let queue = DispatchQueue(label: "JLUCampus.session", qos: .utility)
    private var worker: Worker?
    private var pending: Recovery?
    private var timer: Timer?
    private var sleeping = false
    private var cancelling = false
    private var activeRoute = ""
    var statusChanged: ((Phase) -> Void)?

    @Published private(set) var phase = Phase.offline {
        didSet { statusChanged?(phase); updatePower() }
    }
    @Published var account = ""
    @Published var password = ""
    @Published var ip = ""
    @Published var since = Date()
    @Published var notice = ""
    @Published var adapters: [String] = []
    private var interfaceKinds: [String: String] = [:]
    @Published var device = ""
    @Published private(set) var detectedMAC = ""
    @Published private(set) var manual = ""

    var chosenMAC: String { manual.isEmpty ? detectedMAC : manual }

    func chooseMAC(_ value: String) {
        guard phase == .offline, value.isEmpty || normalizedMAC(value) != nil else { return }
        let next = normalizedMAC(value) ?? ""
        guard manual != next else { return }
        manual = next
        prefs.set(next, forKey: "manual")
        // A changed adapter must be confirmed by a successful manual connection.
        prefs.removeObject(forKey: "network")
        notice = ""
    }
    @Published var remember = false
    @Published var autoLogin = false {
        didSet {
            prefs.set(autoLogin, forKey: "auto")
            if !autoLogin && pending?.trigger == .startup { stop() }
        }
    }
    @Published var reconnect = true {
        didSet {
            prefs.set(reconnect, forKey: "wake")
            if !reconnect && pending?.trigger == .wake { stop() }
        }
    }
    @Published var keep = false {
        didSet { prefs.set(keep, forKey: "keep"); updatePower() }
    }
    @Published var plugged = true {
        didSet { prefs.set(plugged, forKey: "plugged"); updatePower() }
    }
    @Published var ac = false
    @Published var dockHidden = true
    @Published var launch: Int32 = 0
    @Published var quiet = false { didSet { prefs.set(quiet, forKey: "quiet") } }

    func start() {
        prefs.register(defaults: ["wake": true, "plugged": true, "hidden": true])
        powerStart(Unmanaged.passUnretained(self).toOpaque()) { context, event in
            guard let context else { return }
            Unmanaged<Connection>.fromOpaque(context).takeUnretainedValue().powerEvent(event)
        }
        reconnect = prefs.bool(forKey: "wake")
        plugged = prefs.bool(forKey: "plugged")
        keep = prefs.bool(forKey: "keep")
        quiet = prefs.bool(forKey: "quiet")
        manual = prefs.string(forKey: "manual") ?? ""
        setHidden(prefs.bool(forKey: "hidden"))
        refresh()
        remember = prefs.bool(forKey: "remember")
        if remember {
            if let saved = Vault.load() {
                (account, password) = saved
                autoLogin = prefs.bool(forKey: "auto")
            } else {
                notice = "无法读取钥匙串，请重新输入账号和密码。"
            }
        }
        if autoLogin, let known = prefs.string(forKey: "network"), !known.isEmpty {
            pending = Recovery(network: known, trigger: .startup)
            schedule()
        }
    }

    func refresh() {
        launch = launchState()
        readInterfaceKinds()
        adapters = String(cString: campusAdapters()).split(separator: "\n").map(String.init)
        _ = route()
        updatePower()
    }

    private func route() -> String {
        let value = String(cString: campusRoute())
        detectedMAC = String(cString: campusMAC())
        device = value.components(separatedBy: "/").first ?? ""
        return value
    }

    func setHidden(_ value: Bool) {
        guard menuOnly(value) else { notice = "无法切换 Dock 显示模式。"; return }
        dockHidden = value
        prefs.set(value, forKey: "hidden")
    }

    func setLaunch(_ value: Bool) {
        if launch == 2 { launchSettings(); return }
        if !launchSet(value) { notice = "请先移到「应用程序」，再检查系统的登录项权限。" }
        launch = launchState()
        if launch == 2 { launchSettings() }
    }

    func setRemember(_ value: Bool) {
        if !value {
            autoLogin = false
            if !Vault.clear() { notice = "钥匙串清除失败，请检查访问权限。"; return }
            prefs.set(false, forKey: "remember")
            prefs.removeObject(forKey: "network")
        }
        remember = value
    }

    func connect() {
        guard phase == .offline else { return }
        notice = ""
        begin(on: route())
    }

    private func begin(on network: String) {
        guard worker == nil, !sleeping else { return }
        account = account.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !network.isEmpty else { fail("请先接入校园网，再试一次。"); return }
        guard (1...36).contains(account.utf8.count), (1...16).contains(password.utf8.count),
              (account + password).utf8.allSatisfy({ (32...126).contains($0) }) else {
            fail("账号限 1–36 位，密码限 1–16 位，请使用半角英文、数字或符号。")
            return
        }
        guard let mac = normalizedMAC(chosenMAC) else {
            fail("未识别到网卡地址，请点「网卡」选择或填写已登记的地址。")
            return
        }
        guard let job = Worker(account, password, mac, network, online: { [weak self] job, ip in
            self?.connected(job, ip)
        }) else { fail("无法启动认证，请检查登录信息。"); return }
        worker = job
        cancelling = false
        phase = .connecting
        queue.async { [weak self] in
            let result = job.run()
            DispatchQueue.main.async { [weak self] in self?.finished(job, result) }
        }
    }

    private func connected(_ job: Worker, _ address: String) {
        guard worker === job, !cancelling, !sleeping else { return }
        let automatic = pending != nil
        pending = nil
        activeRoute = job.route
        ip = address
        since = Date()
        phase = .online
        if remember && !automatic {
            let saved = Vault.store(account, password)
            prefs.set(saved, forKey: "remember")
            if saved { prefs.set(job.route, forKey: "network") }
            else {
                autoLogin = false
                remember = false
                notice = "已连接，但未能保存密码。请检查钥匙串权限。"
            }
        }
    }

    private func finished(_ job: Worker, _ reason: Int32) {
        guard worker === job else { return }
        worker = nil
        ip = ""
        if cancelling {
            cancelling = false
            if pending != nil { schedule() } else { phase = .offline }
        } else if pending?.retry(reason: reason) == true {
            schedule()
        } else {
            fail(Self.errors[reason] ?? "认证未完成，请检查校园网和账号。")
        }
    }

    func stop() {
        timer?.invalidate()
        pending = nil
        notice = ""
        cancelWorker()
    }

    private func cancelWorker() {
        if let worker {
            cancelling = true
            phase = .stopping
            campusStop(worker.handle)
        } else { phase = .offline }
    }

    private func fail(_ message: String) {
        pending = nil
        phase = .offline
        notice = message
    }

    private func schedule(_ delay: Double? = nil) {
        timer?.invalidate()
        guard let pending else { return }
        phase = .waiting
        guard !sleeping, worker == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: delay ?? pending.delay, repeats: false) {
            [weak self] _ in self?.poll()
        }
    }

    private func poll() {
        guard !sleeping, worker == nil else { return }
        let current = route()
        switch pending?.next(route: current) {
        case .connect: begin(on: current)
        case .wait: schedule(2)
        case .expired: fail("未恢复到上次的网络，请手动连接。")
        default: break
        }
    }

    private func powerEvent(_ event: Int32) {
        if event == 0 && !sleeping {
            sleeping = true
            timer?.invalidate()
            pending = reconnect && phase == .online ? Recovery(network: activeRoute, trigger: .wake) : nil
            cancelWorker()
        } else if event == 1 && sleeping {
            sleeping = false
            if pending != nil && worker == nil { schedule() }
        }
        updatePower()
    }

    private func updatePower() {
        ac = powerAC()
        if !powerKeep(keep && phase == .online && !sleeping && (!plugged || ac)) {
            notice = "系统未能切换保持在线状态。"
        }
    }

    private static let errors: [Int32: String] = [
        2: "校园网未响应。请确认已接入校内网络，并允许访问本地网络。",
        3: "请点「网卡」核对地址。有线用户可在「首次使用帮助」中变更绑定。", 4: "服务器繁忙，请稍后再试。",
        5: "账号或密码有误，请重新输入。", 6: "账号余额不足。", 7: "账号已被冻结。",
        8: "当前 IP 不在允许范围内。", 9: "当前网卡未绑定。请从「首次使用帮助」进入学校自助平台核对。", 10: "在线设备数量已达上限。",
        12: "IP 或网卡与绑定信息不符，请查看「首次使用帮助」。", 13: "请将 IP 设置为自动获取。",
        14: "连接超时，请检查校园网。", 17: "认证端口被占用，请先退出旧版客户端。"
    ]
}

extension Connection {
    // BSD interface order varies, especially on Macs with USB Ethernet adapters.
    private func readInterfaceKinds() {
        interfaceKinds.removeAll()
        #if canImport(SystemConfiguration)
        if let list = SCNetworkInterfaceCopyAll() as? [SCNetworkInterface] {
            for item in list {
                guard let name = SCNetworkInterfaceGetBSDName(item) as String? else { continue }
                let kind = SCNetworkInterfaceGetInterfaceType(item) as String?
                if kind == kSCNetworkInterfaceTypeIEEE80211 as String { interfaceKinds[name] = "Wi-Fi" }
                if kind == kSCNetworkInterfaceTypeEthernet as String { interfaceKinds[name] = "以太网" }
            }
        }
        #endif
    }

    func interfaceLabel(_ name: String) -> String {
        guard !name.isEmpty else { return "等待网络" }
        guard let kind = interfaceKinds[name] else { return name }
        return kind + "（" + name + "）"
    }
}

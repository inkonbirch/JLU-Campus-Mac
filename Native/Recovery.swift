// Pure policy. The UI owns one timer and runs only one session at a time.
struct Recovery {
    enum Action: Equatable { case wait, connect, expired, idle }
    enum Trigger { case wake, startup }
    let network: String
    let trigger: Trigger
    private(set) var attempts = 0
    private(set) var waits = 0
    private(set) var running = false

    var delay: Double { attempts == 0 ? 2 : attempts == 1 ? 5 : 12 }

    mutating func next(route: String) -> Action {
        guard !running else { return .idle }
        guard !network.isEmpty, attempts < 3, waits < 60 else { return .expired }
        guard network == route else {
            waits += 1
            return .wait
        }
        running = true
        attempts += 1
        return .connect
    }

    mutating func retry(reason: Int32) -> Bool {
        running = false
        return attempts < 3 && [2, 4, 14].contains(reason)
    }
}

func normalizedMAC(_ input: String) -> String? {
    let compact = input.uppercased().filter { !":- ".contains($0) }
    let bytes = Array(compact.utf8)
    guard bytes.count == 12, bytes.allSatisfy({ (48...57).contains($0) || (65...70).contains($0) }),
          compact != "000000000000", compact != "FFFFFFFFFFFF" else { return nil }
    return stride(from: 0, to: 12, by: 2).map {
        String(decoding: bytes[$0...($0+1)], as: UTF8.self)
    }.joined(separator: ":")
}

struct Adapter: Equatable {
    let name: String
    let address: String

    init?(_ entry: String) {
        let parts = entry.split(separator: " ")
        guard parts.count == 2, let mac = normalizedMAC(String(parts[1])) else { return nil }
        name = String(parts[0])
        address = mac
    }
}

@main
struct PolicyTests {
    static func main() {
        let campus = "en0/123/255"
        var resume = Recovery(network: campus, trigger: .wake)
        for _ in 0..<59 { precondition(resume.next(route: "en1/123/255") == .wait) }
        for attempt in 1...3 {
            precondition(resume.next(route: campus) == .connect)
            precondition(resume.next(route: campus) == .idle)
            precondition(resume.retry(reason: 14) == (attempt < 3))
        }
        precondition(resume.next(route: campus) == .expired)
        var login = Recovery(network: campus, trigger: .startup)
        for _ in 0..<60 { precondition(login.next(route: "") == .wait) }
        precondition(login.next(route: campus) == .expired)
        var bad = Recovery(network: campus, trigger: .wake)
        precondition(bad.next(route: campus) == .connect)
        precondition(!bad.retry(reason: 5))
        precondition(normalizedMAC("02-ab-cd-01-23-ef") == "02:AB:CD:01:23:EF")
        precondition(normalizedMAC("00:00:00:00:00:00") == nil)
        precondition(normalizedMAC("invalid") == nil)
        precondition(Adapter("en8 02:00:00:00:00:88")?.name == "en8")
        precondition(Adapter("en8 02:00:00:00:00:88")?.address == "02:00:00:00:00:88")
        precondition(Adapter("en0 bad") == nil)
        print("PASS · route gate, timeout, attempt cap, rejection and MAC parsing")
    }
}

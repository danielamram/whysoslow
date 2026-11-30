public struct Diagnoser: Sendable {
    private let historySize: Int
    private var history: [Snapshot] = []

    public init(historySize: Int = Thresholds.sustainedSamples) { self.historySize = historySize }

    public mutating func add(_ s: Snapshot) {
        history.append(s)
        if history.count > historySize { history.removeFirst(history.count - historySize) }
    }

    /// Most severe first; ties keep the order of `allRules`.
    public func findings() -> [Finding] {
        allRules.enumerated()
            .compactMap { i, rule in rule(history).map { (i, $0) } }
            .sorted { ($0.1.severity, -$0.0) > ($1.1.severity, -$1.0) }
            .map(\.1)
    }

    /// The verdict on the app in front, with buttons only when it is heavy.
    public func frontmost() -> Frontmost? {
        guard let s = history.last, let name = s.frontmostApp else { return nil }
        let usage = s.apps.first { $0.name == name && !$0.isSystem }
        let verdict = if let usage, usage.cpuPercent >= Thresholds.frontWorkingHardPercent {
            Copy.frontCores(max(1, Int(usage.cpuPercent / 100)))
        } else if let usage, usage.memoryBytes >= Thresholds.frontHeavyMemoryBytes {
            Copy.frontMemory(Copy.gigabytes(usage.memoryBytes))
        } else {
            Copy.frontLight
        }
        guard verdict != Copy.frontLight, let usage, let pid = usage.pid else {
            return Frontmost(appName: name, pid: usage?.pid, verdict: verdict, fixes: [])
        }
        let quit = Fix.quitApp(pid: pid, bundleID: usage.bundleID, label: Copy.quit(name))
        return Frontmost(appName: name, pid: pid, verdict: verdict, fixes: [quit, .showActivityMonitor])
    }
}

public struct Frontmost: Sendable, Equatable {
    public let appName: String
    public let pid: Int32?
    public let verdict: String
    public let fixes: [Fix]
}

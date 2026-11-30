public struct RunningAppInfo: Sendable, Equatable {
    public let pid: Int32
    public let name: String
    public let bundleID: String?
    public init(pid: Int32, name: String, bundleID: String?) { self.pid = pid; self.name = name; self.bundleID = bundleID }
}

/// Groups processes under the nearest ancestor that is a running app; the rest are grouped by executable name as system.
public func rollUp(_ samples: [ProcessSample], runningApps: [RunningAppInfo]) -> [AppUsage] {
    let parent = Dictionary(samples.map { ($0.pid, $0.ppid) }, uniquingKeysWith: { a, _ in a })
    let apps = Dictionary(runningApps.map { ($0.pid, $0) }, uniquingKeysWith: { a, _ in a })

    func owningApp(_ pid: Int32) -> RunningAppInfo? {
        var current = pid
        var seen = Set<Int32>()
        while seen.insert(current).inserted {
            if let app = apps[current] { return app }
            guard let next = parent[current], next > 0 else { return nil }
            current = next
        }
        return nil
    }

    struct Key: Hashable { let name: String; let pid: Int32? }
    var totals: [Key: (cpu: Double, mem: UInt64, bundle: String?)] = [:]
    for s in samples {
        let key: Key
        var bundle: String? = nil
        if let app = owningApp(s.pid) {
            key = Key(name: app.name, pid: app.pid); bundle = app.bundleID
        } else {
            key = Key(name: executableName(s.path), pid: nil)
        }
        let t = totals[key] ?? (0, 0, bundle)
        totals[key] = (t.cpu + s.cpuPercent, t.mem + s.rssBytes, t.bundle)
    }
    return totals.map { k, v in
        AppUsage(name: k.name, bundleID: v.bundle, pid: k.pid, cpuPercent: v.cpu, memoryBytes: v.mem, isSystem: k.pid == nil)
    }
    .sorted { ($0.cpuPercent, $1.name) > ($1.cpuPercent, $0.name) }
}

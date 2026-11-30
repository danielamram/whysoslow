public enum Severity: Int, Sendable, Comparable {
    case info = 0, noticed = 1, severe = 2
    public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
}

public enum Fix: Sendable, Equatable, Hashable {
    case openSettings(url: String, label: String)
    case quitApp(pid: Int32, bundleID: String?, label: String)
    case showActivityMonitor
}

public struct Finding: Sendable, Equatable, Identifiable {
    public let id: String
    public let severity: Severity
    public let headline: String
    public let detail: String
    public let fixes: [Fix]
}

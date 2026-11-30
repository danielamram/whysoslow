/// Every sentence the user sees. Plain words only.
public enum Copy {
    public static let allClear = "Your Mac is running fine."

    static let lowPower = "Low Power Mode is on, so your Mac is running slower on purpose."
    static func lowBattery(_ percent: Int) -> String { " Battery is at \(percent)%. Plug in." }
    static let lowPowerDetail = "Turn it off in Battery settings when you need full speed."
    static let openBattery = "Open Battery Settings"

    static let heat = "Your Mac is hot and is slowing itself down to cool off."
    static func heatSpeed(_ percent: Int) -> String { "Your Mac is hot and is running at \(percent)% of its speed to cool off." }
    static func heatCulprit(_ app: String) -> String { "\(app) is making it work hardest." }

    static let memory = "Memory is running short."
    static func memoryCulprit(_ app: String, _ size: String) -> String { "\(app) is using \(size)." }

    static func cpuHog(_ app: String) -> String { "\(app) is working the processor hard." }
    static let cpuHogDetail = "It has been busy for a while. Quit it if you're not waiting on it."

    static func backgroundHog(_ name: String) -> String { "Something running in the background (\(name)) is working the processor hard." }
    static let backgroundHogDetail = "It isn't a regular app, so look it up in Activity Monitor before stopping it."

    static let spotlight = "Spotlight is indexing your files. This passes on its own."
    static let windowServer = "Drawing the screen is taking a lot of work. Closing windows you don't need helps."

    static func diskFull(_ free: String) -> String { "Your disk is almost full (\(free) free), which slows everything down." }
    static let diskDetail = "Delete or move large files you don't need."
    static let openStorage = "Open Storage Settings"

    static func quit(_ app: String) -> String { "Quit \(app)" }
    public static let showActivityMonitor = "Show in Activity Monitor"

    public static let frontLabel = "In front"
    static let frontLight = "Light use"
    static func frontCores(_ n: Int) -> String { "Keeping \(n) processor core\(n == 1 ? "" : "s") busy" }
    static func frontMemory(_ size: String) -> String { "Using \(size) of memory" }

    static func gigabytes(_ bytes: UInt64) -> String {
        "\(Int((Double(bytes) / Double(Thresholds.gb)).rounded())) GB"
    }
}

enum SettingsURL {
    static let battery = "x-apple.systempreferences:com.apple.Battery-Settings.extension"
    static let storage = "x-apple.systempreferences:com.apple.settings.Storage"
}

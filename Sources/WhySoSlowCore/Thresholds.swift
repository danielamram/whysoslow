public enum Thresholds {
    static let gb: UInt64 = 1 << 30
    /// Samples a CPU condition must hold for (5 s apart → 15 s).
    public static let sustainedSamples = 3
    static let lowBatteryPercent = 20
    static let cpuHogPercent = 150.0
    static let heatTopAppPercent = 50.0
    /// Intel speed limit (percent of full speed) at or below which heat is reported, and is severe.
    static let speedLimitPercent = 80
    static let severeSpeedLimitPercent = 50
    static let spotlightPercent = 80.0
    static let windowServerPercent = 60.0
    static let swapFractionOfMemory = 0.25
    static let diskMinFreeBytes = 10 * gb
    static let diskMinFreeFraction = 0.05
    /// One full core. Lower than this is normal background activity, not "working hard".
    static let frontWorkingHardPercent = 100.0
    static let frontHeavyMemoryBytes = 2 * gb
}

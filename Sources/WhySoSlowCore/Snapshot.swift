import Foundation

public enum ThermalLevel: Int, Sendable, Codable, Comparable {
    case normal = 0, warm, hot, critical
    public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
}

public enum MemoryPressure: Int, Sendable, Codable, Comparable {
    case normal = 0, warning, critical
    public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
}

public struct PowerReading: Sendable, Codable, Equatable {
    public let percent: Int
    public let onBattery: Bool
    public let charging: Bool
    public init(percent: Int, onBattery: Bool, charging: Bool) {
        self.percent = percent; self.onBattery = onBattery; self.charging = charging
    }
}

public struct MemoryReading: Sendable, Codable, Equatable {
    public let pressure: MemoryPressure
    public let swapUsedBytes: UInt64
    public let physicalBytes: UInt64
    public init(pressure: MemoryPressure, swapUsedBytes: UInt64, physicalBytes: UInt64) {
        self.pressure = pressure; self.swapUsedBytes = swapUsedBytes; self.physicalBytes = physicalBytes
    }
}

public struct DiskReading: Sendable, Codable, Equatable {
    public let freeBytes: UInt64
    public let totalBytes: UInt64
    public init(freeBytes: UInt64, totalBytes: UInt64) { self.freeBytes = freeBytes; self.totalBytes = totalBytes }
}

public struct ProcessSample: Sendable, Codable, Equatable {
    public let pid: Int32
    public let ppid: Int32
    public let cpuPercent: Double
    public let rssBytes: UInt64
    public let path: String
    public init(pid: Int32, ppid: Int32, cpuPercent: Double, rssBytes: UInt64, path: String) {
        self.pid = pid; self.ppid = ppid; self.cpuPercent = cpuPercent; self.rssBytes = rssBytes; self.path = path
    }
}

public struct AppUsage: Sendable, Codable, Equatable {
    public let name: String
    public let bundleID: String?
    public let pid: Int32?
    public let cpuPercent: Double
    public let memoryBytes: UInt64
    public let isSystem: Bool
    public init(name: String, bundleID: String?, pid: Int32?, cpuPercent: Double, memoryBytes: UInt64, isSystem: Bool) {
        self.name = name; self.bundleID = bundleID; self.pid = pid
        self.cpuPercent = cpuPercent; self.memoryBytes = memoryBytes; self.isSystem = isSystem
    }
}

public struct Snapshot: Sendable, Codable, Equatable {
    public let time: Date
    public let lowPowerMode: Bool
    public let power: PowerReading?
    public let thermal: ThermalLevel
    public let memory: MemoryReading
    public let disk: DiskReading
    public let apps: [AppUsage]
    public let frontmostApp: String?
    /// Percent of full speed macOS allows the processor (Intel only; nil on Apple silicon).
    public let cpuSpeedLimit: Int?
    public init(time: Date, lowPowerMode: Bool, power: PowerReading?, thermal: ThermalLevel,
                memory: MemoryReading, disk: DiskReading, apps: [AppUsage], frontmostApp: String?,
                cpuSpeedLimit: Int? = nil) {
        self.time = time; self.lowPowerMode = lowPowerMode; self.power = power; self.thermal = thermal
        self.memory = memory; self.disk = disk; self.apps = apps; self.frontmostApp = frontmostApp
        self.cpuSpeedLimit = cpuSpeedLimit
    }
}

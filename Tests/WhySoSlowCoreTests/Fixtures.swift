import Foundation
@testable import WhySoSlowCore

let GB: UInt64 = 1 << 30

func app(_ name: String, cpu: Double = 1, mem: UInt64 = 100 << 20, system: Bool = false, pid: Int32 = 42) -> AppUsage {
    AppUsage(name: name, bundleID: nil, pid: system ? nil : pid, cpuPercent: cpu, memoryBytes: mem, isSystem: system)
}

extension Snapshot {
    static func fixture(lowPower: Bool = false, power: PowerReading? = PowerReading(percent: 80, onBattery: false, charging: true),
                        thermal: ThermalLevel = .normal, pressure: MemoryPressure = .normal, swap: UInt64 = 0,
                        free: UInt64 = 200 * GB, total: UInt64 = 500 * GB,
                        apps: [AppUsage] = [], front: String? = nil, speedLimit: Int? = nil) -> Snapshot {
        Snapshot(time: Date(), lowPowerMode: lowPower, power: power, thermal: thermal,
                 memory: MemoryReading(pressure: pressure, swapUsedBytes: swap, physicalBytes: 32 * GB),
                 disk: DiskReading(freeBytes: free, totalBytes: total), apps: apps, frontmostApp: front,
                 cpuSpeedLimit: speedLimit)
    }
}

func three(_ s: Snapshot) -> [Snapshot] { [s, s, s] }

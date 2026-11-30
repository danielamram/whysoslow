import AppKit
import Foundation
import IOKit.ps

public protocol SnapshotSource: Sendable {
    func snapshot() async -> Snapshot
}

/// Reads the real machine. One `ps` run per snapshot.
public struct SnapshotCollector: SnapshotSource {
    public init() {}

    public func snapshot() async -> Snapshot {
        let (running, front) = await MainActor.run { () -> ([RunningAppInfo], String?) in
            let apps = NSWorkspace.shared.runningApplications
                .filter { $0.activationPolicy != .prohibited }
                .map { RunningAppInfo(pid: $0.processIdentifier, name: $0.localizedName ?? "App", bundleID: $0.bundleIdentifier) }
            return (apps, NSWorkspace.shared.frontmostApplication?.localizedName)
        }
        return Snapshot(
            time: Date(),
            lowPowerMode: ProcessInfo.processInfo.isLowPowerModeEnabled,
            power: readPower(),
            thermal: readThermal(),
            memory: readMemory(),
            disk: readDisk(),
            apps: rollUp(await readProcesses(), runningApps: running),
            frontmostApp: front,
            cpuSpeedLimit: await readSpeedLimit()
        )
    }
}

func readPower() -> PowerReading? {
    guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
          let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
    let descs = list.compactMap { IOPSGetPowerSourceDescription(info, $0)?.takeUnretainedValue() as? [String: Any] }
    return powerReading(from: descs)
}

/// nil when there is no internal battery (Mac mini, Studio, iMac).
func powerReading(from descriptions: [[String: Any]]) -> PowerReading? {
    guard let d = descriptions.first(where: { $0[kIOPSTypeKey] as? String == kIOPSInternalBatteryType }),
          let current = d[kIOPSCurrentCapacityKey] as? Int,
          let max = d[kIOPSMaxCapacityKey] as? Int, max > 0 else { return nil }
    return PowerReading(
        percent: current * 100 / max,
        onBattery: d[kIOPSPowerSourceStateKey] as? String == kIOPSBatteryPowerValue,
        charging: d[kIOPSIsChargingKey] as? Bool ?? false
    )
}

func readThermal() -> ThermalLevel {
    switch ProcessInfo.processInfo.thermalState {
    case .nominal: .normal
    case .fair: .warm
    case .serious: .hot
    case .critical: .critical
    @unknown default: .normal
    }
}

func readMemory() -> MemoryReading {
    let level: Int32 = sysctlValue("kern.memorystatus_vm_pressure_level") ?? 1
    let pressure: MemoryPressure = level >= 4 ? .critical : level >= 2 ? .warning : .normal
    var swap = xsw_usage()
    var size = MemoryLayout<xsw_usage>.size
    let swapUsed: UInt64 = sysctlbyname("vm.swapusage", &swap, &size, nil, 0) == 0 ? swap.xsu_used : 0
    let physical: UInt64 = sysctlValue("hw.memsize") ?? 0
    return MemoryReading(pressure: pressure, swapUsedBytes: swapUsed, physicalBytes: physical)
}

func readDisk() -> DiskReading {
    let values = try? URL(fileURLWithPath: "/").resourceValues(forKeys: [
        .volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey,
    ])
    return DiskReading(
        freeBytes: UInt64(max(0, values?.volumeAvailableCapacityForImportantUsage ?? 0)),
        totalBytes: UInt64(max(0, values?.volumeTotalCapacity ?? 0))
    )
}

func readProcesses() async -> [ProcessSample] {
    parsePs(await run("/bin/ps", ["-axo", "pid=,ppid=,pcpu=,rss=,comm="]) ?? "")
}

/// Intel Macs report how far macOS has slowed the processor to cool it. Apple silicon doesn't.
func readSpeedLimit() async -> Int? {
    #if arch(x86_64)
    return parseSpeedLimit(await run("/usr/bin/pmset", ["-g", "therm"]) ?? "")
    #else
    return nil
    #endif
}

/// Reads `CPU_Speed_Limit = N` from `pmset -g therm`.
func parseSpeedLimit(_ output: String) -> Int? {
    for line in output.split(separator: "\n") {
        let parts = line.split(separator: "=").map { $0.trimmingCharacters(in: .whitespaces) }
        if parts.count == 2, parts[0] == "CPU_Speed_Limit" { return Int(parts[1]) }
    }
    return nil
}

private func run(_ path: String, _ arguments: [String]) async -> String? {
    await Task.detached {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: path)
        task.arguments = arguments
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice
        guard (try? task.run()) != nil else { return nil }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        return String(decoding: data, as: UTF8.self)
    }.value
}

private func sysctlValue<T: FixedWidthInteger>(_ name: String) -> T? {
    var value: T = 0
    var size = MemoryLayout<T>.size
    return sysctlbyname(name, &value, &size, nil, 0) == 0 ? value : nil
}

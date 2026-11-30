import Testing
@testable import WhySoSlowCore

@Test func realSnapshotLooksSane() async {
    let s = await SnapshotCollector().snapshot()
    #expect(s.memory.physicalBytes > 0)
    #expect(s.disk.totalBytes > s.disk.freeBytes)
    #expect(!s.apps.isEmpty)
    #expect(ThermalLevel(rawValue: s.thermal.rawValue) != nil)
}

@Test func powerFromEmptySourceListIsNil() {
    #expect(powerReading(from: []) == nil)
}

@Test func powerFromInternalBattery() {
    let desc: [String: Any] = ["Type": "InternalBattery", "Current Capacity": 13, "Max Capacity": 100,
                               "Power Source State": "Battery Power", "Is Charging": false]
    #expect(powerReading(from: [desc]) == PowerReading(percent: 13, onBattery: true, charging: false))
}

@Test func speedLimitParsesFromPmset() {
    let intel = """
    Note: No thermal warning level has been recorded
    2026-11-30 10:00:00 +0200 CPU Power notify
    \tCPU_Scheduler_Limit \t= 100
    \tCPU_Available_CPUs \t= 8
    \tCPU_Speed_Limit \t= 62
    """
    #expect(parseSpeedLimit(intel) == 62)
    // Apple silicon prints only notes.
    #expect(parseSpeedLimit("Note: No CPU power status has been recorded\n") == nil)
}

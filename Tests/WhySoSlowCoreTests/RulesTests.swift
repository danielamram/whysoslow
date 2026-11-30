import Testing
@testable import WhySoSlowCore

@Test func lowPowerOnBatteryLow() throws {
    let f = try #require(ruleLowPower([.fixture(lowPower: true, power: PowerReading(percent: 13, onBattery: true, charging: false))]))
    #expect(f.headline.contains("Low Power Mode is on"))
    #expect(f.headline.contains("Battery is at 13%. Plug in."))
    #expect(f.severity == .noticed)
    guard case .openSettings = f.fixes.first else { Issue.record("expected openSettings"); return }
}

@Test func lowPowerNoBattery() throws {
    let f = try #require(ruleLowPower([.fixture(lowPower: true, power: nil)]))
    #expect(f.headline == "Low Power Mode is on, so your Mac is running slower on purpose.")
}

@Test func lowPowerOffIsNil() {
    #expect(ruleLowPower([.fixture()]) == nil)
}

@Test func cpuSpikeIgnored() {
    let calm = Snapshot.fixture(apps: [app("Xcode", cpu: 10)])
    let hot = Snapshot.fixture(apps: [app("Xcode", cpu: 300)])
    #expect(ruleCpuHog([calm, calm, hot]) == nil)
    #expect(ruleCpuHog([hot]) == nil)
}

@Test func cpuSustained() throws {
    let f = try #require(ruleCpuHog(three(.fixture(apps: [app("Xcode", cpu: 300, pid: 7)]))))
    #expect(f.headline == "Xcode is working the processor hard.")
    #expect(f.fixes == [.quitApp(pid: 7, bundleID: nil, label: "Quit Xcode"), .showActivityMonitor])
}

@Test func systemProcessNeverGetsQuitFix() throws {
    let h = three(.fixture(apps: [app("WindowServer", cpu: 90, system: true)]))
    #expect(ruleCpuHog(h) == nil)
    let f = try #require(ruleWindowServer(h))
    #expect(f.severity == .info)
    #expect(f.fixes.isEmpty)
}

@Test func spotlightSustained() {
    let h = three(.fixture(apps: [app("mds_stores", cpu: 50, system: true), app("mdworker_shared", cpu: 40, system: true)]))
    #expect(ruleSpotlight(h)?.severity == .info)
}

@Test func memoryNamesBiggestApp() throws {
    let s = Snapshot.fixture(pressure: .warning, apps: [app("Safari", mem: 2 * GB), app("Simulator", mem: 11 * GB, pid: 9)])
    let f = try #require(ruleMemory([s]))
    #expect(f.detail == "Simulator is using 11 GB.")
    #expect(f.fixes == [.quitApp(pid: 9, bundleID: nil, label: "Quit Simulator")])
    #expect(f.severity == .noticed)
}

@Test func memoryCriticalIsSevere() {
    #expect(ruleMemory([.fixture(pressure: .critical)])?.severity == .severe)
}

@Test func swapAloneTriggersMemoryOnlyWhileGrowing() {
    #expect(ruleMemory(three(.fixture(swap: 9 * GB))) == nil)
    #expect(ruleMemory([.fixture(swap: 7 * GB), .fixture(swap: 8 * GB), .fixture(swap: 9 * GB)]) != nil)
    #expect(ruleMemory([.fixture(swap: 1 * GB), .fixture(swap: 2 * GB), .fixture(swap: 4 * GB)]) == nil)
}

@Test func heatFromThermal() {
    #expect(ruleHeat([.fixture(thermal: .hot)])?.severity == .noticed)
    #expect(ruleHeat([.fixture(thermal: .critical)])?.severity == .severe)
    #expect(ruleHeat([.fixture(thermal: .warm)]) == nil)
}

@Test func heatCulpritMustBeSustained() throws {
    let busy = Snapshot.fixture(thermal: .hot, apps: [app("Blender", cpu: 400, pid: 3)])
    let f = try #require(ruleHeat(three(busy)))
    #expect(f.detail.contains("Blender"))
    #expect(f.fixes == [.quitApp(pid: 3, bundleID: nil, label: "Quit Blender")])
    let blip = try #require(ruleHeat([.fixture(thermal: .hot), .fixture(thermal: .hot), busy]))
    #expect(blip.fixes.isEmpty)
}

@Test func cpuHogPicksStableCulprit() throws {
    // Order in the latest sample flips, but Xcode is busier across the window.
    let a = Snapshot.fixture(apps: [app("Xcode", cpu: 400, pid: 1), app("Chrome", cpu: 200, pid: 2)])
    let b = Snapshot.fixture(apps: [app("Chrome", cpu: 300, pid: 2), app("Xcode", cpu: 290, pid: 1)])
    #expect(ruleCpuHog([a, a, b])?.headline == "Xcode is working the processor hard.")
    #expect(ruleCpuHog([a, b, a])?.headline == "Xcode is working the processor hard.")
}

@Test func backgroundWorkIsReported() throws {
    let h = three(.fixture(apps: [app("com.apple.WebKit.WebContent", cpu: 400, system: true)]))
    let f = try #require(ruleBackgroundHog(h))
    #expect(f.headline.contains("com.apple.WebKit.WebContent"))
    #expect(f.fixes == [.showActivityMonitor])
    #expect(ruleBackgroundHog([.fixture(), .fixture(), h[0]]) == nil)
}

@Test func backgroundRuleSkipsProcessesWithTheirOwnRule() {
    let h = three(.fixture(apps: [app("WindowServer", cpu: 200, system: true), app("mds_stores", cpu: 200, system: true)]))
    #expect(ruleBackgroundHog(h) == nil)
}

@Test func diskThresholds() {
    #expect(ruleDiskFull([.fixture(free: 9 * GB, total: 1000 * GB)]) != nil)
    #expect(ruleDiskFull([.fixture(free: 40 * GB, total: 500 * GB)]) == nil)
    #expect(ruleDiskFull([.fixture(free: 20 * GB, total: 500 * GB)]) != nil)
    #expect(ruleDiskFull([.fixture(free: 9 * GB, total: 1000 * GB)])?.headline == "Your disk is almost full (9 GB free), which slows everything down.")
}

@Test func heatFromIntelSpeedLimit() throws {
    let f = try #require(ruleHeat([.fixture(speedLimit: 62)]))
    #expect(f.headline == "Your Mac is hot and is running at 62% of its speed to cool off.")
    #expect(f.severity == .noticed)
    #expect(ruleHeat([.fixture(speedLimit: 40)])?.severity == .severe)
    #expect(ruleHeat([.fixture(speedLimit: 90)]) == nil)
    #expect(ruleHeat([.fixture(speedLimit: 100)]) == nil)
    // A full-speed limit doesn't add a number to the thermal sentence.
    #expect(ruleHeat([.fixture(thermal: .hot, speedLimit: 100)])?.headline == "Your Mac is hot and is slowing itself down to cool off.")
}

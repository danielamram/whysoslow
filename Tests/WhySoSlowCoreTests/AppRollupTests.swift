import Testing
@testable import WhySoSlowCore

private func p(_ pid: Int32, _ ppid: Int32, _ cpu: Double, _ rss: UInt64, _ path: String) -> ProcessSample {
    ProcessSample(pid: pid, ppid: ppid, cpuPercent: cpu, rssBytes: rss, path: path)
}

@Test func helpersRollUpToApp() {
    var samples = [p(100, 1, 5, 1000, "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")]
    for i in 0..<40 {
        samples.append(p(Int32(200 + i), 100, 1, 10, "/Applications/Google Chrome.app/Contents/Frameworks/Google Chrome Helper (Renderer)"))
    }
    let apps = rollUp(samples, runningApps: [RunningAppInfo(pid: 100, name: "Google Chrome", bundleID: "com.google.Chrome")])
    #expect(apps.count == 1)
    #expect(apps[0].name == "Google Chrome")
    #expect(apps[0].pid == 100)
    #expect(apps[0].cpuPercent == 45)
    #expect(apps[0].memoryBytes == 1400)
    #expect(apps[0].isSystem == false)
}

@Test func terminalChildrenRollUpToTerminal() {
    let samples = [
        p(10, 1, 1, 1, "/Applications/iTerm.app/Contents/MacOS/iTerm2"),
        p(11, 10, 0, 1, "-zsh"),
        p(12, 11, 1, 1, "make"),
        p(13, 12, 90, 1, "/usr/bin/cc1"),
    ]
    let apps = rollUp(samples, runningApps: [RunningAppInfo(pid: 10, name: "iTerm2", bundleID: nil)])
    #expect(apps.map(\.name) == ["iTerm2"])
    #expect(apps[0].cpuPercent == 92)
}

@Test func orphansAreSystem() {
    let apps = rollUp([p(300, 1, 40, 5, "/System/Library/PrivateFrameworks/SkyLight.framework/Resources/WindowServer")], runningApps: [])
    #expect(apps.count == 1)
    #expect(apps[0].name == "WindowServer")
    #expect(apps[0].isSystem)
    #expect(apps[0].pid == nil)
}

@Test func ppidCycleDoesNotHang() {
    let apps = rollUp([p(1, 2, 1, 1, "a"), p(2, 1, 1, 1, "b")], runningApps: [])
    #expect(apps.count == 2)
}

@Test func sortedByCpuDescending() {
    let apps = rollUp([p(1, 0, 1, 1, "a"), p(2, 0, 9, 1, "b")], runningApps: [])
    #expect(apps.map(\.name) == ["b", "a"])
}

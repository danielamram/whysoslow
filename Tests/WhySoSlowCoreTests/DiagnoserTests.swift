import Testing
@testable import WhySoSlowCore

@Test func rankingStable() {
    var d = Diagnoser()
    let s = Snapshot.fixture(lowPower: true, pressure: .critical, free: 5 * GB)
    for _ in 0..<3 { d.add(s) }
    #expect(d.findings().map(\.id) == ["memory", "lowPower", "diskFull"])
    #expect(d.findings() == d.findings())
}

@Test func allClear() {
    var d = Diagnoser()
    d.add(.fixture(apps: [app("Mail", cpu: 2)]))
    #expect(d.findings().isEmpty)
}

@Test func historyIsBounded() {
    var d = Diagnoser(historySize: 3)
    let hot = Snapshot.fixture(apps: [app("Xcode", cpu: 300)])
    for _ in 0..<3 { d.add(hot) }
    #expect(d.findings().map(\.id) == ["cpuHog"])
    d.add(.fixture(apps: [app("Xcode", cpu: 5)]))
    #expect(d.findings().isEmpty)
}

@Test func frontmostVerdicts() {
    func verdict(_ a: AppUsage) -> String? {
        var d = Diagnoser(); d.add(.fixture(apps: [a], front: a.name)); return d.frontmost()?.verdict
    }
    #expect(verdict(app("WhatsApp", cpu: 3, mem: 540 << 20)) == "Light use")
    #expect(verdict(app("Xcode", cpu: 220)) == "Keeping 2 processor cores busy")
    #expect(verdict(app("Xcode", cpu: 120)) == "Keeping 1 processor core busy")
    #expect(verdict(app("Chrome", cpu: 3, mem: 6 * GB)) == "Using 6 GB of memory")
    // A third of a core is normal for a terminal; it must not contradict an all-clear headline.
    #expect(verdict(app("iTerm2", cpu: 40)) == "Light use")
}

@Test func frontmostCarriesAppIdentity() {
    var d = Diagnoser()
    d.add(.fixture(apps: [app("Xcode", cpu: 220, pid: 6)], front: "Xcode"))
    #expect(d.frontmost()?.appName == "Xcode")
    #expect(d.frontmost()?.pid == 6)
}

@Test func frontmostOffersFixesOnlyWhenHeavy() {
    func fixes(_ a: AppUsage) -> [Fix]? {
        var d = Diagnoser(); d.add(.fixture(apps: [a], front: a.name)); return d.frontmost()?.fixes
    }
    #expect(fixes(app("WhatsApp", cpu: 3, mem: 540 << 20)) == [])
    #expect(fixes(app("iTerm2", cpu: 3, mem: 4 * GB, pid: 5)) == [.quitApp(pid: 5, bundleID: nil, label: "Quit iTerm2"), .showActivityMonitor])
    #expect(fixes(app("Xcode", cpu: 220, pid: 6)) == [.quitApp(pid: 6, bundleID: nil, label: "Quit Xcode"), .showActivityMonitor])
}

@Test func allClearIsShort() {
    #expect(Copy.allClear == "Your Mac is running fine.")
}

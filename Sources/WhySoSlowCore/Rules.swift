// Each rule reads a short history of snapshots (newest last) and returns at most one finding.

/// True when the last `sustainedSamples` snapshots all satisfy `condition`.
private func sustained(_ history: [Snapshot], _ condition: (Snapshot) -> Bool) -> Bool {
    history.count >= Thresholds.sustainedSamples && history.suffix(Thresholds.sustainedSamples).allSatisfy(condition)
}

private func cpu(of name: String, in s: Snapshot) -> Double {
    s.apps.filter { $0.name == name }.reduce(0) { $0 + $1.cpuPercent }
}

private func quitFix(_ app: AppUsage) -> Fix? {
    app.pid.map { .quitApp(pid: $0, bundleID: app.bundleID, label: Copy.quit(app.name)) }
}

/// Apps in the latest sample over `percent` in every sample of the window, busiest on average first.
/// Ranking by the window average (not the latest sample) keeps the named culprit from flickering.
private func sustainedBusy(_ history: [Snapshot], over percent: Double, _ include: (AppUsage) -> Bool) -> [AppUsage] {
    guard let s = history.last, history.count >= Thresholds.sustainedSamples else { return [] }
    let window = history.suffix(Thresholds.sustainedSamples)
    func average(_ name: String) -> Double { window.reduce(0) { $0 + cpu(of: name, in: $1) } / Double(window.count) }
    return s.apps
        .filter { a in include(a) && window.allSatisfy { cpu(of: a.name, in: $0) >= percent } }
        .sorted { (average($0.name), $1.name) > (average($1.name), $0.name) }
}

/// Processes that have a rule of their own.
private func hasOwnRule(_ name: String) -> Bool {
    name == "WindowServer" || name == "mds_stores" || name.hasPrefix("mdworker")
}

func ruleLowPower(_ history: [Snapshot]) -> Finding? {
    guard let s = history.last, s.lowPowerMode else { return nil }
    var headline = Copy.lowPower
    if let p = s.power, p.onBattery, p.percent <= Thresholds.lowBatteryPercent {
        headline += Copy.lowBattery(p.percent)
    }
    return Finding(id: "lowPower", severity: .noticed, headline: headline, detail: Copy.lowPowerDetail,
                   fixes: [.openSettings(url: SettingsURL.battery, label: Copy.openBattery)])
}

func ruleHeat(_ history: [Snapshot]) -> Finding? {
    guard let s = history.last else { return nil }
    let limit = s.cpuSpeedLimit ?? 100
    guard s.thermal >= .hot || limit <= Thresholds.speedLimitPercent else { return nil }
    let culprit = sustainedBusy(history, over: Thresholds.heatTopAppPercent) { !$0.isSystem }.first
    let severe = s.thermal == .critical || limit <= Thresholds.severeSpeedLimitPercent
    return Finding(id: "heat", severity: severe ? .severe : .noticed,
                   headline: limit < 100 ? Copy.heatSpeed(limit) : Copy.heat,
                   detail: culprit.map { Copy.heatCulprit($0.name) } ?? "",
                   fixes: culprit.flatMap(quitFix).map { [$0] } ?? [])
}

func ruleMemory(_ history: [Snapshot]) -> Finding? {
    guard let s = history.last else { return nil }
    let m = s.memory
    // macOS keeps swap long after a shortage ends, so swap alone counts only while it is still growing.
    let swapHeavy = Double(m.swapUsedBytes) > Double(m.physicalBytes) * Thresholds.swapFractionOfMemory
        && history.count >= Thresholds.sustainedSamples
        && m.swapUsedBytes > history.suffix(Thresholds.sustainedSamples).first!.memory.swapUsedBytes
    guard m.pressure >= .warning || swapHeavy else { return nil }
    let biggest = s.apps.filter { !$0.isSystem }.max { $0.memoryBytes < $1.memoryBytes }
    return Finding(id: "memory", severity: m.pressure == .critical ? .severe : .noticed, headline: Copy.memory,
                   detail: biggest.map { Copy.memoryCulprit($0.name, Copy.gigabytes($0.memoryBytes)) } ?? "",
                   fixes: biggest.flatMap(quitFix).map { [$0] } ?? [])
}

func ruleCpuHog(_ history: [Snapshot]) -> Finding? {
    guard let hog = sustainedBusy(history, over: Thresholds.cpuHogPercent, { !$0.isSystem }).first else { return nil }
    return Finding(id: "cpuHog", severity: .noticed, headline: Copy.cpuHog(hog.name), detail: Copy.cpuHogDetail,
                   fixes: (quitFix(hog).map { [$0] } ?? []) + [.showActivityMonitor])
}

/// Busy work that belongs to no app (web content, launchd agents, tmux builds). No Quit button: it isn't an app.
func ruleBackgroundHog(_ history: [Snapshot]) -> Finding? {
    guard let hog = sustainedBusy(history, over: Thresholds.cpuHogPercent, { $0.isSystem && !hasOwnRule($0.name) }).first
    else { return nil }
    return Finding(id: "backgroundHog", severity: .noticed, headline: Copy.backgroundHog(hog.name),
                   detail: Copy.backgroundHogDetail, fixes: [.showActivityMonitor])
}

func ruleSpotlight(_ history: [Snapshot]) -> Finding? {
    let indexing = sustained(history) { s in
        s.apps.filter { $0.isSystem && ($0.name == "mds_stores" || $0.name.hasPrefix("mdworker")) }
            .reduce(0) { $0 + $1.cpuPercent } >= Thresholds.spotlightPercent
    }
    return indexing ? Finding(id: "spotlight", severity: .info, headline: Copy.spotlight, detail: "", fixes: []) : nil
}

func ruleWindowServer(_ history: [Snapshot]) -> Finding? {
    let busy = sustained(history) { cpu(of: "WindowServer", in: $0) >= Thresholds.windowServerPercent }
    return busy ? Finding(id: "windowServer", severity: .info, headline: Copy.windowServer, detail: "", fixes: []) : nil
}

func ruleDiskFull(_ history: [Snapshot]) -> Finding? {
    guard let d = history.last?.disk, d.totalBytes > 0 else { return nil }
    let low = d.freeBytes < Thresholds.diskMinFreeBytes
        || Double(d.freeBytes) < Double(d.totalBytes) * Thresholds.diskMinFreeFraction
    guard low else { return nil }
    return Finding(id: "diskFull", severity: .noticed, headline: Copy.diskFull(Copy.gigabytes(d.freeBytes)),
                   detail: Copy.diskDetail, fixes: [.openSettings(url: SettingsURL.storage, label: Copy.openStorage)])
}

/// Tie-break order within a severity.
let allRules: [@Sendable ([Snapshot]) -> Finding?] = [
    ruleLowPower, ruleHeat, ruleMemory, ruleCpuHog, ruleBackgroundHog, ruleSpotlight, ruleWindowServer, ruleDiskFull,
]

import Foundation
import Observation
import WhySoSlowCore

@MainActor @Observable
final class Monitor {
    var findings: [Finding] = []
    var frontmost: Frontmost?

    private let source: SnapshotSource
    private let interval: Duration
    private var diagnoser = Diagnoser()
    private var loop: Task<Void, Never>?
    private var observers: [NSObjectProtocol] = []
    private var checking = false

    init(source: SnapshotSource, interval: Duration = .seconds(5)) {
        self.source = source
        self.interval = interval
    }

    func start() {
        guard loop == nil else { return }
        loop = Task { [weak self] in
            while !Task.isCancelled {
                await self?.checkNow()
                try? await Task.sleep(for: self?.interval ?? .seconds(5))
            }
        }
        let names: [Notification.Name] = [.NSProcessInfoPowerStateDidChange, ProcessInfo.thermalStateDidChangeNotification]
        observers = names.map { name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in await self?.checkNow() }
            }
        }
    }

    func checkNow() async {
        // A power or heat change can ask for a check while one is running; a second sample
        // seconds later would shorten the "sustained for 15 s" window, so skip it.
        guard !checking else { return }
        checking = true
        defer { checking = false }
        diagnoser.add(await source.snapshot())
        findings = diagnoser.findings()
        frontmost = diagnoser.frontmost()
    }
}

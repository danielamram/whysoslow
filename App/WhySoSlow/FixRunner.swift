import AppKit
import WhySoSlowCore

enum FixRunner {
    static func label(_ fix: Fix) -> String {
        switch fix {
        case .openSettings(_, let label), .quitApp(_, _, let label): label
        case .showActivityMonitor: Copy.showActivityMonitor
        }
    }

    @MainActor
    static func run(_ fix: Fix) {
        switch fix {
        case .openSettings(let url, _):
            if let url = URL(string: url) { NSWorkspace.shared.open(url) }
        case .quitApp(let pid, let bundleID, _):
            // Normal quit: the app can still ask to save. Never force-quit.
            // Check the bundle ID so a reused pid can't take down a different app.
            guard let app = NSRunningApplication(processIdentifier: pid), app.bundleIdentifier == bundleID else { return }
            app.terminate()
        case .showActivityMonitor:
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.ActivityMonitor") {
                NSWorkspace.shared.openApplication(at: url, configuration: .init())
            }
        }
    }
}

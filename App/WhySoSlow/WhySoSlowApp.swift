import SwiftUI
import WhySoSlowCore

/// One monitor for the app's lifetime. SwiftUI may create the App struct more than once,
/// so it can't own the monitor through @State and also start it from init.
@MainActor private let sharedMonitor = Monitor(source: SnapshotCollector())

@main
struct WhySoSlowApp: App {
    private let monitor = sharedMonitor

    var body: some Scene {
        MenuBarExtra {
            PopoverView(monitor: monitor)
        } label: {
            Image(nsImage: menuBarIcon(for: monitor.findings.first?.severity))
        }
        .menuBarExtraStyle(.window)
    }

    init() {
        // Start sampling at launch, not when the popover first opens.
        sharedMonitor.start()
        _ = updaterController
        // After launch finishes, so the window can come to the front.
        DispatchQueue.main.async { showWelcomeOnFirstLaunch() }
    }
}

/// The "Drag" mark on a 24-unit grid: a ring dragging a trail. All fine (or info only): white template,
/// two trail lines. Slowing: orange (noticed) or red (severe), with a third, heavier trail line.
@MainActor
func menuBarIcon(for severity: Severity?) -> NSImage {
    let color: NSColor? = switch severity {
    case .severe: .systemRed
    case .noticed: .systemOrange
    default: nil
    }
    let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
        let s: CGFloat = 18 / 24
        (color ?? .black).setStroke()
        func stroke(_ path: NSBezierPath) {
            path.lineWidth = 2.2 * s
            path.lineCapStyle = .round
            path.stroke()
        }
        let r: CGFloat = 6.4
        stroke(NSBezierPath(ovalIn: NSRect(x: (16 - r) * s, y: (12 - r) * s, width: 2 * r * s, height: 2 * r * s)))
        // Trail lines as (startX, endX, y).
        let lines: [(CGFloat, CGFloat, CGFloat)] = color == nil
            ? [(1.4, 7.4, 9.2), (3.6, 7.6, 14.8)]
            : [(2.6, 7.6, 7.8), (0.8, 7.2, 12), (3.4, 7.6, 16.2)]
        let trail = NSBezierPath()
        for (x0, x1, y) in lines {
            trail.move(to: NSPoint(x: x0 * s, y: y * s))
            trail.line(to: NSPoint(x: x1 * s, y: y * s))
        }
        stroke(trail)
        return true
    }
    image.isTemplate = color == nil
    image.accessibilityDescription = color == nil ? "WhySoSlow: all fine" : "WhySoSlow: something is slowing your Mac"
    return image
}

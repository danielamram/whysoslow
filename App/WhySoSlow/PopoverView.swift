import AppKit
import SwiftUI
import WhySoSlowCore

/// One status card, extra causes as small cards, the app in front, and a quiet footer.
struct PopoverView: View {
    let monitor: Monitor

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let top = monitor.findings.first {
                FindingCard(finding: top, showsDetailAndFixes: true)
            } else {
                StatusCard(symbol: "checkmark.circle.fill", tint: .green, title: Copy.allClear)
            }
            ForEach(monitor.findings.dropFirst()) { FindingCard(finding: $0, showsDetailAndFixes: false) }

            if let front = monitor.frontmost {
                Text(Copy.frontLabel.uppercased()).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    .padding(.horizontal, 10).padding(.top, 4)
                FrontRow(front: front)
            }

            Divider()
            HStack {
                Text("WhySoSlow").font(.caption).foregroundStyle(.tertiary)
                Spacer()
                SettingsMenu()
            }
        }
        .padding(12)
        .frame(width: 320)
    }
}

private extension Severity {
    var tint: Color {
        switch self {
        case .severe: .red
        case .noticed: .orange
        case .info: .blue
        }
    }
    var symbol: String {
        switch self {
        case .severe: "exclamationmark.octagon.fill"
        case .noticed: "exclamationmark.triangle.fill"
        case .info: "info.circle.fill"
        }
    }
}

private struct StatusCard<Extra: View>: View {
    let symbol: String
    let tint: Color
    let title: String
    var detail: String = ""
    @ViewBuilder var extra: Extra

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: symbol).foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).fixedSize(horizontal: false, vertical: true)
                if !detail.isEmpty {
                    Text(detail).font(.subheadline).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                extra
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
    }
}

extension StatusCard where Extra == EmptyView {
    init(symbol: String, tint: Color, title: String, detail: String = "") {
        self.init(symbol: symbol, tint: tint, title: title, detail: detail) { EmptyView() }
    }
}

private struct FindingCard: View {
    let finding: Finding
    let showsDetailAndFixes: Bool

    var body: some View {
        let s = finding.severity
        StatusCard(symbol: s.symbol, tint: s.tint, title: finding.headline,
                   detail: showsDetailAndFixes ? finding.detail : "") {
            if showsDetailAndFixes, let first = finding.fixes.first {
                HStack {
                    Button(FixRunner.label(first)) { FixRunner.run(first) }.buttonStyle(.borderedProminent)
                    if finding.fixes.count > 1 {
                        Button(FixRunner.label(finding.fixes[1])) { FixRunner.run(finding.fixes[1]) }
                    }
                }
                .controlSize(.small)
                .padding(.top, 2)
            }
        }
    }
}

/// The app in front with its icon; actions live in a "…" menu so the row stays quiet.
private struct FrontRow: View {
    let front: Frontmost

    var body: some View {
        HStack(spacing: 8) {
            Image(nsImage: icon).resizable().frame(width: 24, height: 24)
            VStack(alignment: .leading, spacing: 1) {
                Text(front.appName).font(.subheadline.weight(.medium))
                Text(front.verdict).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if !front.fixes.isEmpty {
                Menu {
                    ForEach(front.fixes, id: \.self) { fix in
                        Button(FixRunner.label(fix)) { FixRunner.run(fix) }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }
        }
        .padding(.horizontal, 10)
    }

    private var icon: NSImage {
        front.pid.flatMap { NSRunningApplication(processIdentifier: $0)?.icon }
            ?? NSWorkspace.shared.frontmostApplication?.icon
            ?? NSImage(systemSymbolName: "app", accessibilityDescription: nil)!
    }
}

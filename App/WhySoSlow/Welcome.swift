import ServiceManagement
import SwiftUI

/// Shown once, on first launch: a menu-bar-only app otherwise seems to do nothing when opened.
@MainActor private var welcomeWindow: NSWindow?

@MainActor
func showWelcomeOnFirstLaunch() {
    let key = "didShowWelcome"
    guard !UserDefaults.standard.bool(forKey: key) else { return }
    UserDefaults.standard.set(true, forKey: key)

    let window = NSWindow(contentViewController: NSHostingController(rootView: WelcomeView {
        welcomeWindow?.close()
        welcomeWindow = nil
    }))
    window.title = "Welcome to WhySoSlow"
    window.styleMask = [.titled, .closable]
    window.isReleasedWhenClosed = false
    window.center()
    welcomeWindow = window
    NSApp.activate(ignoringOtherApps: true)
    window.makeKeyAndOrderFront(nil)
}

private struct WelcomeView: View {
    let done: () -> Void
    @State private var openAtLogin = true

    var body: some View {
        VStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 72, height: 72)
            Text("WhySoSlow is in your menu bar")
                .font(.title2.bold())
            HStack(spacing: 6) {
                Text("Look for")
                Image(nsImage: menuBarIcon(for: nil))
                Text("at the top right of your screen.")
            }
            Text("It stays plain while your Mac is fine and turns orange when something slows it down. Click it to see why.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Toggle("Open WhySoSlow when I log in", isOn: $openAtLogin)
                .padding(.top, 4)
            Button("Got it") {
                if openAtLogin { try? SMAppService.mainApp.register() }
                done()
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
        }
        .padding(24)
        .frame(width: 380)
    }
}

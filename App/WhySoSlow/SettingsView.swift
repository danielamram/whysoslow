import ServiceManagement
import SwiftUI

/// The gear menu: open at login, and quit (a menu-bar-only app has no other way out).
struct SettingsMenu: View {
    @State private var openAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Menu {
            Toggle("Open at login", isOn: $openAtLogin)
                .onChange(of: openAtLogin) { _, on in
                    do {
                        if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                    } catch {
                        openAtLogin = SMAppService.mainApp.status == .enabled
                    }
                }
            Button("Check for Updates…") { updaterController.checkForUpdates(nil) }
            Divider()
            Button("Quit WhySoSlow") { NSApplication.shared.terminate(nil) }
        } label: {
            Image(systemName: "gearshape")
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
    }
}

import Sparkle

/// Sparkle's standard updater. It asks the user before turning on automatic checks
/// (on the second launch) and reads the feed URL and public key from Info.plist.
@MainActor let updaterController = SPUStandardUpdaterController(
    startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil
)

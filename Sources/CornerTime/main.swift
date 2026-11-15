import AppKit

let delegate = AppDelegate()
let bundleID = Bundle.main.bundleIdentifier ?? "local.cornertime.desktop"
guard let instance = AppInstance(identifier: bundleID, receiver: delegate, reopen: #selector(AppDelegate.reopenFromAnotherInstance(_:))) else {
    exit(EXIT_SUCCESS)
}
let app = NSApplication.shared
app.delegate = delegate
#if DEBUG
app.setActivationPolicy(CommandLine.arguments.contains("--check-fullscreen") ? .regular : .accessory)
#else
app.setActivationPolicy(.accessory)
#endif
withExtendedLifetime(instance) { app.run() }

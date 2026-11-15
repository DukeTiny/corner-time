import AppKit
import Darwin

final class FullScreenMonitor {
    struct DisplayState {
        let isFullScreen: Bool
        let applicationIdentifiers: Set<String>
        let primaryApplicationIdentifier: String?
    }

    private typealias MainConnection = @convention(c) () -> Int32
    private typealias CopySpaces = @convention(c) (Int32) -> Unmanaged<CFArray>?
    private let library = dlopen("/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics", RTLD_LAZY)
    private let connection: MainConnection?
    private let copySpaces: CopySpaces?

    init() {
        if let library,
           let main = dlsym(library, "CGSMainConnectionID"),
           let copy = dlsym(library, "CGSCopyManagedDisplaySpaces") {
            connection = unsafeBitCast(main, to: MainConnection.self)
            copySpaces = unsafeBitCast(copy, to: CopySpaces.self)
        } else {
            connection = nil
            copySpaces = nil
        }
    }

    deinit { if let library { dlclose(library) } }

    func states(displays: [ConnectedDisplay]) -> [String: DisplayState] {
        // Space type distinguishes native fullscreen from a maximized desktop window.
        guard let connection, let copySpaces,
              let raw = copySpaces(connection())?.takeRetainedValue() as? [[String: Any]],
              let primary = NSScreen.screens.first else { return [:] }
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        let frontmostPID = NSWorkspace.shared.frontmostApplication?.processIdentifier
        var result: [String: DisplayState] = [:]
        var bundleIDs: [pid_t: String] = [:]
        for entry in raw {
            guard let identifier = entry["Display Identifier"] as? String,
                  let current = entry["Current Space"] as? [String: Any],
                  let type = (current["type"] as? NSNumber)?.intValue else { continue }
            let targets = identifier == "Main" ? displays : displays.filter { $0.id.caseInsensitiveCompare(identifier) == .orderedSame }
            for display in targets {
                var applications = Set<String>()
                var primaryApplication: String?
                var frontmostApplication: String?
                if type == 4 {
                    for window in windows {
                        guard let layer = window[kCGWindowLayer as String] as? Int, layer >= 0,
                              (window[kCGWindowAlpha as String] as? Double ?? 1) > 0,
                              let pid = window[kCGWindowOwnerPID as String] as? Int32,
                              let bounds = window[kCGWindowBounds as String] as? NSDictionary,
                              let quartz = CGRect(dictionaryRepresentation: bounds) else { continue }
                        let frame = CGRect(x: quartz.minX, y: primary.frame.maxY - quartz.maxY, width: quartz.width, height: quartz.height)
                        let screen = display.screen.frame
                        let intersection = frame.intersection(screen)
                        // Includes both halves of Split View, excluding small floating utilities.
                        guard !intersection.isNull, intersection.width >= screen.width * 0.2,
                              intersection.height >= screen.height * 0.7 else { continue }
                        let id: String?
                        if let cached = bundleIDs[pid] {
                            id = cached
                        } else if let app = NSRunningApplication(processIdentifier: pid), app.activationPolicy == .regular {
                            id = app.bundleIdentifier
                        } else {
                            id = nil
                        }
                        if let id {
                            bundleIDs[pid] = id
                            applications.insert(id)
                            if layer == 0 {
                                if primaryApplication == nil { primaryApplication = id }
                                if pid == frontmostPID { frontmostApplication = id }
                            }
                        }
                    }
                }
                result[display.id] = DisplayState(isFullScreen: type == 4, applicationIdentifiers: applications,
                                                  primaryApplicationIdentifier: frontmostApplication ?? primaryApplication)
            }
        }
        return result
    }
}

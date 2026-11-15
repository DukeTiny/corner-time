#if DEBUG
import AppKit
import SwiftUI
import CornerTimeCore

final class AppDiagnostics: NSObject, NSWindowDelegate {
    private let store: ClockStore
    private let overlays: OverlayController
    private let output: URL
    private weak var statusButton: NSStatusBarButton?
    private var checks: [String: Bool] = [:]
    private var captures: [String] = []
    private var window: NSWindow?
    private var systemPanels: [[String: Any]] = []
    private var fullScreenPanels: [[String: Any]] = []
    private var fullScreenContext: [String: Any] = [:]
    private var fullScreenDisplayID: String?
    private var fullScreenTimeout: DispatchWorkItem?
    private static var active: AppDiagnostics?

    private init(store: ClockStore, overlays: OverlayController, output: URL) {
        self.store = store
        self.overlays = overlays
        self.output = output
        super.init()
    }

    static func run(store: ClockStore, overlays: OverlayController, output: URL, statusButton: NSStatusBarButton?) {
        let diagnostics = AppDiagnostics(store: store, overlays: overlays, output: output)
        diagnostics.statusButton = statusButton
        active = diagnostics
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { diagnostics.checkBehavior() }
    }

    private func checkBehavior() {
        do { try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true) }
        catch { finish(error: error.localizedDescription); return }
        var prefs = ClockPreferences()
        prefs.hideForMenuBar = false
        prefs.hideOnHover = false
        prefs.dateStyle = .none
        prefs.showSeconds = true
        prefs.localeIdentifier = "zh_CN"
        prefs.font = .monospaced
        prefs.fontSize = 16
        store.preferences = prefs
        let panels = overlays.diagnosticPanels()
        checks["displayDetection"] = !store.displays.isEmpty && panels.count == store.displays.count
        checks["mousePassthrough"] = panels.allSatisfy { $0["mousePassthrough"] as? Bool == true }
        checks["nonActivating"] = panels.allSatisfy { $0["canBecomeKey"] as? Bool == false }
        checks["topSafeAreaLayout"] = panels.allSatisfy { $0["insideSafeArea"] as? Bool == true }
        checks["allSpaces"] = panels.allSatisfy { $0["allSpaces"] as? Bool == true }
        checks["fullScreenConfiguration"] = panels.allSatisfy { $0["fullScreenAuxiliary"] as? Bool == true && $0["level"] as? Int == NSWindow.Level.statusBar.rawValue + 1 }
        checks["clockShowsSeconds"] = store.timeText.filter { $0 == ":" }.count == 2
        checks["statusIconTemplate"] = statusButton?.image === StatusIcon.image && statusButton?.image?.isTemplate == true && statusButton?.image?.size == NSSize(width: 18, height: 18)
        for corner in ClockCorner.allCases {
            store.preferences.corner = corner
            checks["position.\(corner.rawValue)"] = overlays.diagnosticPanels().allSatisfy { $0["insideScreen"] as? Bool == true && $0["insideSafeArea"] as? Bool == true }
        }
        store.preferences.isEnabled = false
        checks["pause"] = overlays.diagnosticPanels().allSatisfy { $0["visible"] as? Bool == false }
        checks["pausedStatusIconRemainsClickable"] = statusButton?.appearsDisabled == true && statusButton?.isEnabled == true && statusButton?.image === StatusIcon.image
        store.preferences.isEnabled = true
        checks["resume"] = overlays.diagnosticPanels().allSatisfy { $0["visible"] as? Bool == true }
        checks["activeStatusIconRestored"] = statusButton?.appearsDisabled == false && statusButton?.image === StatusIcon.image
        store.preferences.aboveApps = false
        checks["normalWindowLevel"] = overlays.diagnosticPanels().allSatisfy { $0["level"] as? Int == NSWindow.Level.normal.rawValue }
        store.preferences.aboveApps = true
        if let display = store.displays.first {
            store.setDisplay(display.id, enabled: false)
            checks["displayOff"] = overlays.diagnosticPanels().first { $0["id"] as? String == display.id }?["visible"] as? Bool == false
            store.setDisplay(display.id, enabled: true, background: true)
            checks["displayOnAndBackground"] = store.preferences.display(display.id) == DisplayPreferences(enabled: true, background: true)
        }
        checkFormatModes()
        checkCustomAppearance()
        checkFullScreenRulesAndShadow()
        checks["saveAndReload"] = store.diagnosticReloadMatches()
        store.preferences.formatMode = .preset
        store.preferences.corner = .topRight
        store.preferences.hideForMenuBar = true
        checkSettingsWindowLifecycle()
    }

    private func checkSettingsWindowLifecycle() {
        guard let delegate = NSApp.delegate as? AppDelegate else {
            checks["settingsWindowOpens"] = false
            capturePage(index: 0)
            return
        }
        func visibleSettingsWindow() -> NSWindow? {
            NSApp.windows.first { $0.isVisible && $0.delegate === delegate }
        }
        delegate.showSettings()
        let window = visibleSettingsWindow()
        checks["settingsWindowOpens"] = window?.contentView != nil
        weak var closedWindow = window
        weak var closedContent = window?.contentView
        window?.performClose(nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            self.checks["settingsCloseReleasesContent"] = closedContent == nil
            self.checks["settingsCloseKeepsOverlays"] = NSApp.isRunning
                && !self.overlays.diagnosticPanels().isEmpty
                && self.overlays.diagnosticPanels().allSatisfy { $0["visible"] as? Bool == true }
            delegate.showSettings()
            let reopened = visibleSettingsWindow()
            self.checks["settingsReopensWithNewContent"] = reopened?.contentView != nil && reopened !== closedWindow
            reopened?.performClose(nil)
            self.capturePage(index: 0)
        }
    }

    private func checkFormatModes() {
        if let first = store.displays.first {
            let otherFrames = overlays.diagnosticPanels().filter { $0["id"] as? String != first.id }.map { $0["frame"] as? String }
            store.setDisplay(first.id, horizontalInset: 54, verticalInset: 27)
            let newOtherFrames = overlays.diagnosticPanels().filter { $0["id"] as? String != first.id }.map { $0["frame"] as? String }
            checks["independentDisplayInsets"] = otherFrames == newOtherFrames && store.preferences.horizontalInset(for: first.id) == 54 && store.preferences.verticalInset(for: first.id) == 27
        }
        store.preferences.corner = .bottomLeft
        store.preferences.aboveApps = false
        store.preferences.hideForMenuBar = false
        store.preferences.formatMode = .system
        systemPanels = overlays.diagnosticPanels()
        checks["systemFixedTopRight"] = systemPanels.allSatisfy { panel in
            guard let id = panel["id"] as? String, let display = store.displays.first(where: { $0.id == id }), let frame = panel["contentFrame"] as? String else { return false }
            let rect = NSRectFromString(frame)
            return abs(rect.maxX - (display.screen.frame.maxX - 12)) < 1 && rect.maxY > display.screen.frame.maxY - 64 && panel["systemAligned"] as? Bool == true
        }
        checks["systemForcesAboveApps"] = systemPanels.allSatisfy { $0["level"] as? Int == NSWindow.Level.statusBar.rawValue + 1 }
        checks["systemAvoidsVisibleMenuBars"] = systemPanels.allSatisfy {
            $0["menuBarVisible"] as? Bool != true || ($0["hiddenByAvoidance"] as? Bool == true && $0["alpha"] as? Double == 0)
        }
        if let first = store.displays.first {
            let before = overlays.diagnosticPanels().map { $0["frame"] as? String }
            store.setDisplay(first.id, horizontalInset: 120, verticalInset: 100)
            checks["systemIgnoresSavedInsets"] = before == overlays.diagnosticPanels().map { $0["frame"] as? String }
            store.setDisplay(first.id, horizontalInset: 54, verticalInset: 27)
        }
        checks["systemFormatSaveAndReload"] = store.diagnosticReloadMatches()
        store.preferences.formatMode = .preset
        checks["customLayoutRestoredAfterSystemMode"] = store.preferences.effectiveCorner == .bottomLeft && !store.preferences.effectiveAboveApps && !store.preferences.effectiveHideForMenuBar
        store.preferences.aboveApps = true
    }

    private func checkCustomAppearance() {
        let family = InstalledFonts.families.first(where: { $0 == "Georgia" }) ?? InstalledFonts.families.first
        let name = family.flatMap { InstalledFonts.defaultFace(in: $0) }
        checks["installedFontDiscovery"] = name != nil && family.map { !InstalledFonts.faces(in: $0).isEmpty } == true
        store.preferences.installedFontName = name
        checks["installedFontRendering"] = name.flatMap { NSFont(name: $0, size: store.preferences.fontSize)?.fontName } == store.preferences.nsFont.fontName
        let installedName = store.preferences.nsFont.fontName
        store.preferences.formatMode = .system
        checks["systemIgnoresInstalledFont"] = store.preferences.installedFontName == name && store.preferences.nsFont.fontName != installedName
        store.preferences.formatMode = .preset
        checks["installedFontRestored"] = store.preferences.nsFont.fontName == installedName
        store.preferences.installedFontName = "CornerTime-Missing-Font-39F5"
        let fallback = store.preferences.nsFont
        store.preferences.installedFontName = nil
        checks["missingFontFallback"] = store.preferences.nsFont == fallback
        store.preferences.installedFontName = name
        let textColor = ClockColor(red: 0.96, green: 0.55, blue: 0.77)
        store.preferences.customTextColor = textColor
        let roundTrip = ClockColor(color: store.preferences.textColor)
        checks["customTextColorRendering"] = roundTrip.map { abs($0.red - textColor.red) < 0.001 && abs($0.green - textColor.green) < 0.001 && abs($0.blue - textColor.blue) < 0.001 } == true
        let colors = [ClockColor(red: 0.21, green: 0.08, blue: 0.3, alpha: 0.8), ClockColor(red: 0.05, green: 0.2, blue: 0.36, alpha: 0.65)]
        for (index, display) in store.displays.enumerated() {
            store.setDisplay(display.id, background: true, backgroundColor: colors[index % colors.count])
        }
        checks["independentBackgroundColors"] = store.displays.enumerated().allSatisfy { index, display in
            store.preferences.backgroundRGBA(for: display.id) == colors[index % colors.count]
        }
        let background = colors[0]
        checks["backgroundColorAlphaConversion"] = ClockColor(color: background.swiftUIColor).map { abs($0.alpha - background.alpha) < 0.001 } == true
        checks["customAppearanceSaveAndReload"] = store.diagnosticReloadMatches()
    }

    private func checkFullScreenRulesAndShadow() {
        let panels = overlays.diagnosticPanels()
        checks["perDisplaySpaceDetection"] = !panels.isEmpty && panels.allSatisfy { $0["spaceKnown"] as? Bool == true }
        checks["desktopHiddenInAllFormats"] = ClockFormatMode.allCases.allSatisfy { mode in
            store.preferences.formatMode = mode
            return overlays.diagnosticPanels().allSatisfy { $0["isFullScreen"] as? Bool == true || $0["alpha"] as? Double == 0 }
        }
        store.preferences.formatMode = .preset
        let corner = store.preferences.effectiveCorner
        func anchors() -> [String: CGPoint] {
            Dictionary(uniqueKeysWithValues: overlays.diagnosticPanels().compactMap { panel in
                guard let id = panel["id"] as? String, let raw = panel["contentFrame"] as? String else { return nil }
                let frame = NSRectFromString(raw)
                return (id, CGPoint(x: corner.isRight ? frame.maxX : frame.minX, y: corner.isTop ? frame.maxY : frame.minY))
            })
        }
        let before = anchors()
        store.preferences.shadow.radius = 16
        store.preferences.shadow.horizontalOffset = -12
        store.preferences.shadow.verticalOffset = 14
        store.preferences.shadow.opacity = 0.7
        checks["shadowPreservesClockAlignment"] = !before.isEmpty && before == anchors()
        checks["shadowWindowFitsDisplay"] = overlays.diagnosticPanels().allSatisfy { $0["insideScreen"] as? Bool == true }
        store.preferences.excludedApplications = [ExcludedApplication(bundleIdentifier: "com.apple.Safari", name: "Safari")]
        checks["shadowAndExclusionsSaveAndReload"] = store.diagnosticReloadMatches()
        store.preferences.shadow.radius = 4
        store.preferences.shadow.horizontalOffset = 0
        store.preferences.shadow.verticalOffset = 2
    }

    private func capturePage(index: Int) {
        let pages = SettingsPage.allCases
        guard index < pages.count * 2 else {
            if CommandLine.arguments.contains("--check-fullscreen") { checkFullScreen() }
            else { finish(error: nil) }
            return
        }
        let systemMode = index >= pages.count
        store.preferences.formatMode = systemMode ? .system : .preset
        let page = pages[index % pages.count]
        let captureName = (systemMode ? "system-" : "") + page.rawValue
        let view = NSHostingView(rootView: SettingsView(store: store, initialPage: page))
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 710), styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = "Corner Time — \(page.title)"
        window.contentView = view
        window.isReleasedWhenClosed = false
        window.center()
        window.makeKeyAndOrderFront(nil)
        self.window = window
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            view.layoutSubtreeIfNeeded()
            view.displayIfNeeded()
            let pdf = view.dataWithPDF(inside: view.bounds)
            do {
                try pdf.write(to: self.output.appendingPathComponent("\(captureName).pdf"))
                if let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                    view.cacheDisplay(in: view.bounds, to: bitmap)
                    if let png = bitmap.representation(using: .png, properties: [:]) {
                        let name = "\(captureName).png"
                        try png.write(to: self.output.appendingPathComponent(name))
                        self.captures.append(name)
                    }
                }
                self.checks["render.\(captureName)"] = !pdf.isEmpty
            } catch {
                self.checks["render.\(captureName)"] = false
            }
            window.close()
            self.window = nil
            self.checks["closeSettingsKeepsClockRunning"] = NSApp.isRunning && self.overlays.diagnosticPanels().allSatisfy { $0["visible"] as? Bool == true }
            self.capturePage(index: index + 1)
        }
    }

    private func checkFullScreen() {
        guard let display = store.displays.first else { finish(error: "No display for fullscreen check"); return }
        store.preferences.formatMode = .system
        store.preferences.hideOnHover = false
        NSApp.setActivationPolicy(.regular)
        fullScreenDisplayID = display.id
        let frame = NSRect(x: display.screen.frame.midX - 300, y: display.screen.frame.midY - 200, width: 600, height: 400)
        let window = NSWindow(contentRect: frame, styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        window.title = "Corner Time 全屏显示验证"
        window.collectionBehavior = [.fullScreenPrimary]
        window.isReleasedWhenClosed = false
        window.delegate = self
        self.window = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        let timeout = DispatchWorkItem { [weak self] in self?.finish(error: "Fullscreen transition timed out") }
        fullScreenTimeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 25, execute: timeout)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { window.toggleFullScreen(nil) }
    }

    func window(_ window: NSWindow, willUseFullScreenPresentationOptions proposedOptions: NSApplication.PresentationOptions) -> NSApplication.PresentationOptions {
        proposedOptions.subtracting([.hideMenuBar, .hideDock]).union([.autoHideMenuBar, .autoHideDock])
    }

    func windowDidEnterFullScreen(_ notification: Notification) {
        checks["systemEnteredFullScreen"] = window?.styleMask.contains(.fullScreen) == true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            self.fullScreenPanels = self.overlays.diagnosticPanels()
            self.fullScreenContext = ["options": NSApp.currentSystemPresentationOptions.rawValue, "menuWindows": self.overlays.diagnosticMenuWindows(), "appActive": NSApp.isActive, "frontmostApp": NSWorkspace.shared.frontmostApplication?.localizedName ?? "", "menuVisible": NSMenu.menuBarVisible(), "windowFrame": NSStringFromRect(self.window?.frame ?? .zero), "visibleFrame": NSStringFromRect(self.window?.screen?.visibleFrame ?? .zero)]
            if let panel = self.fullScreenPanels.first(where: { $0["id"] as? String == self.fullScreenDisplayID }) {
                let menuVisible = panel["menuBarVisible"] as? Bool == true
                let hidden = panel["hiddenByAvoidance"] as? Bool == true
                let alpha = panel["alpha"] as? Double ?? -1
                self.checks["systemFullScreenVisibility"] = panel["onActiveSpace"] as? Bool == true && panel["visible"] as? Bool == true && (menuVisible ? (hidden && alpha == 0) : (!hidden && alpha == 1))
                self.checks["systemShowsOverFullScreenWithHiddenMenu"] = !NSMenu.menuBarVisible() && !hidden && alpha == 1 && panel["onActiveSpace"] as? Bool == true
            } else {
                self.checks["systemFullScreenVisibility"] = false
                self.checks["systemShowsOverFullScreenWithHiddenMenu"] = false
            }
            self.checks["nativeFullScreenSpaceDetected"] = self.fullScreenPanels.first { $0["id"] as? String == self.fullScreenDisplayID }?["isFullScreen"] as? Bool == true
            self.store.preferences.hideForMenuBar = false
            let ownID = Bundle.main.bundleIdentifier ?? ""
            let position = ClockPosition(corner: .bottomLeft, horizontalInset: 34, verticalInset: 26)
            let systemFrames = self.overlays.diagnosticPanels().map { $0["contentFrame"] as? String }
            if let displayID = self.fullScreenDisplayID {
                self.store.preferences.applicationPositions[displayID] = [ownID: ApplicationClockPosition(name: "Corner Time Check", position: position)]
            }
            self.checks["systemIgnoresApplicationPosition"] = self.overlays.diagnosticPanels().map { $0["contentFrame"] as? String } == systemFrames
            for mode in [ClockFormatMode.preset, .custom] {
                self.store.preferences.formatMode = mode
                let active = self.overlays.diagnosticPanels().first { $0["id"] as? String == self.fullScreenDisplayID }
                self.checks["fullscreenShows.\(mode.rawValue)"] = active?["alpha"] as? Double == 1
            }
            if let displayID = self.fullScreenDisplayID,
               let display = self.store.displays.first(where: { $0.id == displayID }),
               let active = self.overlays.diagnosticPanels().first(where: { $0["id"] as? String == displayID }),
               let frame = active["contentFrame"] as? String {
                let rect = NSRectFromString(frame)
                self.checks["fullScreenUsesApplicationPosition"] = abs(rect.minX - display.screen.frame.minX - position.horizontalInset) < 1
                    && abs(rect.minY - display.screen.frame.minY - position.verticalInset) < 1
            } else {
                self.checks["fullScreenUsesApplicationPosition"] = false
            }
            self.checks["applicationPositionSaveAndReload"] = self.store.diagnosticReloadMatches()
            self.store.preferences.applicationPositions = [:]
            self.store.preferences.excludedApplications = [ExcludedApplication(bundleIdentifier: ownID, name: "Corner Time Check")]
            let blocked = self.overlays.diagnosticPanels().first { $0["id"] as? String == self.fullScreenDisplayID }
            self.checks["excludedFullScreenApplicationHidden"] = (blocked?["fullScreenApplications"] as? [String])?.contains(ownID) == true && blocked?["alpha"] as? Double == 0
            self.store.preferences.excludedApplications = []
            let restored = self.overlays.diagnosticPanels().first { $0["id"] as? String == self.fullScreenDisplayID }
            self.checks["removedExclusionRestoresFullScreenClock"] = restored?["alpha"] as? Double == 1
            self.store.preferences.formatMode = .system
            self.window?.toggleFullScreen(nil)
        }
    }

    func windowDidExitFullScreen(_ notification: Notification) {
        fullScreenTimeout?.cancel()
        checks["systemExitedFullScreen"] = window?.styleMask.contains(.fullScreen) == false
        window?.close()
        window = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            self.checks["systemRestoresMenuAvoidanceAfterFullScreen"] = self.overlays.diagnosticPanels().allSatisfy {
                $0["menuBarVisible"] as? Bool != true || ($0["hiddenByAvoidance"] as? Bool == true && $0["alpha"] as? Double == 0)
            }
            self.checks["desktopHiddenAfterFullScreenExit"] = self.overlays.diagnosticPanels().allSatisfy { $0["isFullScreen"] as? Bool == true || $0["alpha"] as? Double == 0 }
            self.finish(error: nil)
        }
    }

    func windowDidFailToEnterFullScreen(_ window: NSWindow) {
        finish(error: "Failed to enter fullscreen")
    }

    private func finish(error: String?) {
        fullScreenTimeout?.cancel()
        let report: [String: Any] = [
            "passed": error == nil && !checks.isEmpty && checks.values.allSatisfy { $0 },
            "checks": checks,
            "panels": overlays.diagnosticPanels(),
            "systemPanels": systemPanels,
            "fullScreenPanels": fullScreenPanels,
            "fullScreenContext": fullScreenContext,
            "time": store.timeText,
            "captures": captures,
            "error": error ?? "",
            "system": ProcessInfo.processInfo.operatingSystemVersionString
        ]
        if let data = try? JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: output.appendingPathComponent("report.json"))
        }
        NSApp.terminate(nil)
    }
}
#endif

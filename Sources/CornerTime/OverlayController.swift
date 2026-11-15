import AppKit
import SwiftUI
import Combine
import CornerTimeCore

private final class ClockPanel: NSPanel {
    let layout = ClockPanelLayout()

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class OverlayController {
    private let store: ClockStore
    private var panels: [String: ClockPanel] = [:]
    private var hiddenPanels: Set<String> = []
    private var menuBarHeights: [String: CGFloat] = [:]
    private var visibilityTimer: Timer?
    private var timeSubscription: AnyCancellable?
    private var screenObserver: NSObjectProtocol?
    private var spaceObserver: NSObjectProtocol?
    private var activationObserver: NSObjectProtocol?
    private let fullScreenMonitor = FullScreenMonitor()
    private var fullScreenStates: [String: FullScreenMonitor.DisplayState] = [:]
    private var contentFrames: [String: CGRect] = [:]
    private var positions: [String: ClockPosition] = [:]

    init(store: ClockStore) {
        self.store = store
        screenObserver = NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            self?.rebuild()
        }
        spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.refresh()
        }
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in
            self?.updateVisibility(animated: false)
        }
        timeSubscription = store.$timeText.removeDuplicates().receive(on: DispatchQueue.main).sink { [weak self] _ in
            self?.layoutPanels()
        }
        rebuild()
    }

    deinit {
        visibilityTimer?.invalidate()
        timeSubscription?.cancel()
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        if let spaceObserver { NSWorkspace.shared.notificationCenter.removeObserver(spaceObserver) }
        if let activationObserver { NSWorkspace.shared.notificationCenter.removeObserver(activationObserver) }
    }

    func rebuild() {
        for panel in panels.values { panel.close() }
        panels.removeAll()
        hiddenPanels.removeAll()
        menuBarHeights.removeAll()
        contentFrames.removeAll()
        store.refreshDisplays()
        for display in store.displays {
            let panel = ClockPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.title = "Corner Time — \(display.name)"
            panel.isReleasedWhenClosed = false
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.ignoresMouseEvents = true
            panel.hidesOnDeactivate = false
            panel.isMovable = false
            panel.animationBehavior = .none
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            panel.contentView = NSHostingView(rootView: ClockPanelFace(store: store, displayID: display.id, layout: panel.layout))
            panels[display.id] = panel
        }
        refresh()
    }

    func refresh() {
        let prefs = store.preferences
        for display in store.displays {
            guard let panel = panels[display.id] else { continue }
            panel.level = prefs.effectiveAboveApps ? NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1) : .normal
        }
        updateVisibility(animated: false, relayout: true)
        for display in store.displays {
            guard let panel = panels[display.id] else { continue }
            if prefs.isEnabled && prefs.display(display.id).enabled {
                panel.orderFrontRegardless()
            } else {
                panel.orderOut(nil)
            }
        }
        updateVisibilityTimer()
    }

    private func layoutPanels() {
        let prefs = store.preferences
        let textSize = (store.timeText as NSString).size(withAttributes: [.font: prefs.nsFont])
        for display in store.displays {
            guard let panel = panels[display.id] else { continue }
            let background = prefs.display(display.id).background
            let size = CGSize(width: ceil(textSize.width) + (background ? 18 : 8), height: ceil(textSize.height) + (background ? 10 : 4))
            let frame: CGRect
            if prefs.followsSystemFormat {
                let height = menuBarHeights[display.id] ?? max(NSStatusBar.system.thickness, display.screen.safeAreaInsets.top)
                frame = ClockPlacement.systemFrame(screen: display.screen.frame, size: size, menuBarHeight: height)
            } else {
                let position = positions[display.id] ?? prefs.position(for: display.id)
                frame = ClockPlacement.frame(screen: display.screen.frame, size: size, corner: position.corner, horizontalInset: position.horizontalInset, verticalInset: position.verticalInset, topSafeInset: display.screen.safeAreaInsets.top)
            }
            contentFrames[display.id] = frame
            let safeTop = prefs.followsSystemFormat ? 0 : display.screen.safeAreaInsets.top
            let available = CGRect(x: display.screen.frame.minX, y: display.screen.frame.minY, width: display.screen.frame.width, height: display.screen.frame.height - safeTop)
            let panelFrame = frame.insetBy(dx: -prefs.shadow.padding, dy: -prefs.shadow.padding).intersection(available)
            let insets = EdgeInsets(top: panelFrame.maxY - frame.maxY, leading: frame.minX - panelFrame.minX, bottom: frame.minY - panelFrame.minY, trailing: panelFrame.maxX - frame.maxX)
            panel.layout.updateShadowInsets(insets)
            if panel.frame != panelFrame { panel.setFrame(panelFrame, display: true) }
        }
    }

    private func updateVisibilityTimer() {
        visibilityTimer?.invalidate()
        visibilityTimer = nil
        guard store.preferences.isEnabled,
              store.displays.contains(where: { store.preferences.display($0.id).enabled }) else { return }
        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in self?.updateVisibility() }
        timer.tolerance = 0.05
        RunLoop.main.add(timer, forMode: .common)
        visibilityTimer = timer
    }

    private func updateVisibility(animated: Bool = true, relayout: Bool = false) {
        let prefs = store.preferences
        let pointer = NSEvent.mouseLocation
        fullScreenStates = fullScreenMonitor.states(displays: store.displays)
        let resolved = Dictionary(uniqueKeysWithValues: store.displays.map { display in
            (display.id, prefs.position(for: display.id, applicationID: fullScreenStates[display.id]?.primaryApplicationIdentifier))
        })
        let positionChanged = resolved != positions
        positions = resolved
        let menuRects = prefs.effectiveHideForMenuBar && positions.values.contains(where: { $0.corner.isTop }) ? visibleMenuBarRects() : []
        let menuBarHeightChanged = prefs.followsSystemFormat && updateMenuBarHeights(menuRects)
        if relayout || positionChanged || menuBarHeightChanged { layoutPanels() }
        for display in store.displays {
            guard let panel = panels[display.id], prefs.isEnabled, prefs.display(display.id).enabled else { continue }
            let state = fullScreenStates[display.id]
            let contextHidden = ClockVisibility.shouldHideForContext(isFullScreen: state?.isFullScreen == true, applicationIdentifiers: state?.applicationIdentifiers ?? [], excludedApplications: prefs.excludedApplications)
            let hidden = contextHidden || ClockVisibility.shouldHide(clock: contentFrames[display.id] ?? panel.frame, screen: display.screen.frame, pointer: pointer, corner: positions[display.id]?.corner ?? prefs.effectiveCorner, hideForMenuBar: prefs.effectiveHideForMenuBar, hideOnHover: prefs.hideOnHover, menuBarRects: menuRects)
            let wasHidden = hiddenPanels.contains(display.id)
            guard hidden != wasHidden || !animated else { continue }
            if hidden { hiddenPanels.insert(display.id) }
            else { hiddenPanels.remove(display.id) }
            let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            if !animated || reduceMotion || contextHidden {
                panel.alphaValue = hidden ? 0 : 1
            } else {
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = hidden ? 0.12 : 0.2
                    panel.animator().alphaValue = hidden ? 0 : 1
                }
            }
        }
    }

    private func updateMenuBarHeights(_ menuRects: [CGRect]) -> Bool {
        var changed = false
        for display in store.displays {
            let screen = display.screen.frame
            if let rect = menuRects.first(where: { $0.intersects(screen) && $0.maxY >= screen.maxY - 1 && $0.width >= screen.width / 2 }), menuBarHeights[display.id] != rect.height {
                menuBarHeights[display.id] = rect.height
                changed = true
            }
        }
        return changed
    }

    #if DEBUG
    func diagnosticMenuWindows() -> [[String: Any]] {
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.filter { $0[kCGWindowLayer as String] as? Int == Int(CGWindowLevelForKey(.mainMenuWindow)) }.map {
            ["owner": $0[kCGWindowOwnerName as String] ?? "", "bounds": $0[kCGWindowBounds as String] ?? [:], "alpha": $0[kCGWindowAlpha as String] ?? 1, "name": $0[kCGWindowName as String] ?? ""]
        }
    }

    func diagnosticPanels() -> [[String: Any]] {
        let menuRects = visibleMenuBarRects()
        return store.displays.compactMap { display in
            guard let panel = panels[display.id] else { return nil }
            return [
                "display": display.name,
                "id": display.id,
                "visible": panel.isVisible,
                "onActiveSpace": panel.isOnActiveSpace,
                "menuBarVisible": menuRects.contains { $0.intersects(display.screen.frame) && $0.maxY >= display.screen.frame.maxY - 1 },
                "alpha": Double(panel.alphaValue),
                "mousePassthrough": panel.ignoresMouseEvents,
                "canBecomeKey": panel.canBecomeKey,
                "level": panel.level.rawValue,
                "allSpaces": panel.collectionBehavior.contains(.canJoinAllSpaces),
                "fullScreenAuxiliary": panel.collectionBehavior.contains(.fullScreenAuxiliary),
                "frame": NSStringFromRect(panel.frame),
                "contentFrame": NSStringFromRect(contentFrames[display.id] ?? panel.frame),
                "isFullScreen": fullScreenStates[display.id]?.isFullScreen ?? false,
                "spaceKnown": fullScreenStates[display.id] != nil,
                "fullScreenApplications": Array(fullScreenStates[display.id]?.applicationIdentifiers ?? []).sorted(),
                "insideScreen": display.screen.frame.contains(panel.frame),
                "topSafeInset": display.screen.safeAreaInsets.top,
                "insideSafeArea": panel.frame.maxY <= display.screen.frame.maxY - display.screen.safeAreaInsets.top,
                "systemAligned": store.preferences.followsSystemFormat,
                "hiddenByAvoidance": hiddenPanels.contains(display.id)
            ]
        }
    }
    #endif

    private func visibleMenuBarRects() -> [CGRect] {
        guard NSMenu.menuBarVisible(), let primary = NSScreen.screens.first,
              let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return [] }
        let menuLevel = Int(CGWindowLevelForKey(.mainMenuWindow))
        return windows.compactMap { item in
            guard let layer = item[kCGWindowLayer as String] as? Int, layer == menuLevel,
                  (item[kCGWindowAlpha as String] as? Double ?? 1) > 0,
                  let bounds = item[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: bounds),
                  rect.height > 0, rect.height <= 64, rect.width > 100 else { return nil }
            return CGRect(x: rect.minX, y: primary.frame.maxY - rect.maxY, width: rect.width, height: rect.height)
        }
    }
}

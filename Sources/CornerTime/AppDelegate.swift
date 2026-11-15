import AppKit
import Carbon
import SwiftUI
import CornerTimeCore

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private var store: ClockStore!
    private var overlays: OverlayController!
    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?
    private var menu: NSMenu!
    private var settingsRequested = false

    @objc func reopenFromAnotherInstance(_ notification: Notification) {
        showSettings()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        if CommandLine.arguments.contains("--self-check") {
            let defaults = UserDefaults(suiteName: "local.cornertime.selfcheck.\(UUID().uuidString)")!
            store = ClockStore(defaults: defaults)
        } else {
            store = ClockStore()
        }
        #else
        store = ClockStore()
        #endif
        overlays = OverlayController(store: store)
        store.onPreferencesChange = { [weak self] in
            self?.overlays.refresh()
            self?.updateStatusIcon()
        }
        configureMainMenu()
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.toolTip = "Corner Time · 角落时钟"
        updateStatusIcon()
        menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        statusItem.menu = menu
        rebuildMenu()
        #if DEBUG
        if let index = CommandLine.arguments.firstIndex(of: "--self-check"), CommandLine.arguments.indices.contains(index + 1) {
            let output = URL(fileURLWithPath: CommandLine.arguments[index + 1])
            AppDiagnostics.run(store: store, overlays: overlays, output: output, statusButton: statusItem.button)
            return
        }
        #endif
        let launchEvent = NSAppleEventManager.shared().currentAppleEvent
        let launchedAtLogin = launchEvent?.paramDescriptor(forKeyword: keyAELaunchedAsLogInItem) != nil
        if settingsRequested || !launchedAtLogin || CommandLine.arguments.contains("--settings") {
            showSettings()
        }
    }

    private func configureMainMenu() {
        let bar = NSMenu()
        let appEntry = NSMenuItem()
        let appMenu = NSMenu(title: "Corner Time")
        appMenu.addItem(item("设置…", action: #selector(showSettings), key: ","))
        appMenu.addItem(.separator())
        appMenu.addItem(item("退出 Corner Time", action: #selector(quit), key: "q"))
        appEntry.submenu = appMenu
        bar.addItem(appEntry)

        let editEntry = NSMenuItem()
        let editMenu = NSMenu(title: "编辑")
        for (title, action, key) in [("撤销", "undo:", "z"), ("剪切", "cut:", "x"), ("复制", "copy:", "c"), ("粘贴", "paste:", "v"), ("全选", "selectAll:", "a")] {
            editMenu.addItem(NSMenuItem(title: title, action: Selector(action), keyEquivalent: key))
        }
        editEntry.submenu = editMenu
        bar.addItem(editEntry)

        let windowEntry = NSMenuItem()
        let windowMenu = NSMenu(title: "窗口")
        windowMenu.addItem(NSMenuItem(title: "关闭窗口", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"))
        windowMenu.addItem(NSMenuItem(title: "最小化", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m"))
        windowEntry.submenu = windowMenu
        bar.addItem(windowEntry)
        NSApp.mainMenu = bar
        NSApp.windowsMenu = windowMenu
    }

    private func updateStatusIcon() {
        guard let statusItem else { return }
        statusItem.button?.image = StatusIcon.image
        statusItem.button?.appearsDisabled = !store.preferences.isEnabled
        statusItem.button?.toolTip = store.preferences.isEnabled ? "Corner Time · 角落时钟" : "Corner Time · 角落时钟已暂停"
    }

    func menuWillOpen(_ menu: NSMenu) {
        rebuildMenu()
        store.refreshLoginStatus()
    }

    private func rebuildMenu() {
        menu.removeAllItems()
        let title = NSMenuItem(title: "Corner Time", action: nil, keyEquivalent: "")
        title.isEnabled = false
        menu.addItem(title)
        menu.addItem(.separator())
        let enabled = item("显示角落时钟", action: #selector(toggleEnabled), key: "")
        enabled.state = store.preferences.isEnabled ? .on : .off
        menu.addItem(enabled)
        let above = item("置于应用之上", action: #selector(toggleAbove), key: "")
        above.state = store.preferences.effectiveAboveApps ? .on : .off
        above.isEnabled = !store.preferences.followsSystemFormat
        menu.addItem(above)
        let formats = NSMenuItem(title: "时间格式", action: nil, keyEquivalent: "")
        let formatMenu = NSMenu()
        for (index, mode) in ClockFormatMode.allCases.enumerated() {
            let choice = item(mode.title, action: #selector(selectFormat(_:)), key: "")
            choice.tag = index
            choice.state = store.preferences.formatMode == mode ? .on : .off
            formatMenu.addItem(choice)
        }
        formats.submenu = formatMenu
        menu.addItem(formats)
        let corners = NSMenuItem(title: "默认时钟位置", action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        for (index, corner) in ClockCorner.allCases.enumerated() {
            let choice = item(corner.title, action: #selector(selectCorner(_:)), key: "")
            choice.tag = index
            choice.state = store.preferences.effectiveCorner == corner ? .on : .off
            choice.isEnabled = !store.preferences.followsSystemFormat
            submenu.addItem(choice)
        }
        corners.submenu = submenu
        corners.isEnabled = !store.preferences.followsSystemFormat
        menu.addItem(corners)
        menu.addItem(.separator())
        menu.addItem(item("设置…", action: #selector(showSettings), key: ","))
        menu.addItem(.separator())
        menu.addItem(item("退出 Corner Time", action: #selector(quit), key: "q"))
    }

    private func item(_ title: String, action: Selector, key: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func toggleEnabled() { store.preferences.isEnabled.toggle() }
    @objc private func toggleAbove() {
        guard !store.preferences.followsSystemFormat else { return }
        store.preferences.aboveApps.toggle()
    }
    @objc private func selectFormat(_ sender: NSMenuItem) {
        guard ClockFormatMode.allCases.indices.contains(sender.tag) else { return }
        store.preferences.formatMode = ClockFormatMode.allCases[sender.tag]
    }
    @objc private func selectCorner(_ sender: NSMenuItem) {
        guard !store.preferences.followsSystemFormat, ClockCorner.allCases.indices.contains(sender.tag) else { return }
        store.preferences.corner = ClockCorner.allCases[sender.tag]
    }

    @objc func showSettings() {
        guard statusItem != nil else {
            settingsRequested = true
            return
        }
        store.refreshLoginStatus()
        if settingsWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 760, height: 710), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            window.title = "Corner Time 设置"
            window.minSize = NSSize(width: 720, height: 678)
            window.contentView = NSHostingView(rootView: SettingsView(store: store))
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
            window.center()
            window.setFrameAutosaveName("CornerTimeSettingsWindow")
            settingsWindow = window
        }
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, window === settingsWindow else { return }
        window.contentView = nil
        settingsWindow = nil
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationWillTerminate(_ notification: Notification) { store.save() }
    @objc private func quit() { NSApp.terminate(nil) }
}

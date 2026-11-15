import AppKit
import Combine
import CornerTimeCore
import ServiceManagement

struct ConnectedDisplay: Identifiable {
    let id: String
    let name: String
    let screen: NSScreen
    let isMain: Bool
}

final class ClockStore: ObservableObject {
    static let preferencesKey = "clock.preferences.v1"
    private let defaults: UserDefaults
    private var formatter: ClockFormatter
    private var tickTimer: Timer?
    private var systemPreferencesTimer: Timer?
    private var saveWork: DispatchWorkItem?
    private var observers: [NSObjectProtocol] = []
    var onPreferencesChange: (() -> Void)?

    @Published var preferences: ClockPreferences {
        didSet {
            formatter = ClockFormatter(preferences: preferences)
            updateTime()
            scheduleTick()
            updateSystemPreferencesTimer()
            saveWork?.cancel()
            let work = DispatchWorkItem { [weak self] in self?.save() }
            saveWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2, execute: work)
            onPreferencesChange?()
        }
    }
    @Published private(set) var timeText = ""
    @Published private(set) var displays: [ConnectedDisplay] = []
    @Published private(set) var loginEnabled = false
    @Published var loginError: String?
    @Published var storageError: String?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let loaded: ClockPreferences
        if let data = defaults.data(forKey: Self.preferencesKey),
           let decoded = try? JSONDecoder().decode(ClockPreferences.self, from: data) {
            loaded = decoded.normalized()
        } else {
            loaded = ClockPreferences()
        }
        preferences = loaded
        formatter = ClockFormatter(preferences: loaded)
        updateTime()
        refreshDisplays()
        refreshLoginStatus()
        scheduleTick()
        updateSystemPreferencesTimer()
        for name in [NSNotification.Name.NSSystemTimeZoneDidChange, .NSSystemClockDidChange, NSLocale.currentLocaleDidChangeNotification, NSApplication.didBecomeActiveNotification] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                self?.refreshClock()
            })
        }
        observers.append(NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.refreshClock()
        })
    }

    func refreshClock() {
        formatter = ClockFormatter(preferences: preferences)
        updateTime()
        scheduleTick()
    }

    private func updateTime() {
        let text = formatter.string(from: Date())
        if text != timeText { timeText = text }
    }

    private func scheduleTick() {
        tickTimer?.invalidate()
        let delay = ClockFormatter.delayToNextTick(now: Date(), interval: formatter.refreshInterval)
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            self?.updateTime()
            self?.scheduleTick()
        }
        timer.tolerance = formatter.refreshInterval == 1 ? 0.025 : 0.2
        RunLoop.main.add(timer, forMode: .common)
        tickTimer = timer
    }

    private func updateSystemPreferencesTimer() {
        systemPreferencesTimer?.invalidate()
        systemPreferencesTimer = nil
        guard preferences.followsSystemFormat else { return }
        let timer = Timer(timeInterval: 5, repeats: true) { [weak self] _ in
            guard let self, SystemClockSettings.current() != self.formatter.systemSettings else { return }
            self.refreshClock()
        }
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        systemPreferencesTimer = timer
    }

    func save() {
        do {
            defaults.set(try JSONEncoder().encode(preferences.normalized()), forKey: Self.preferencesKey)
            storageError = nil
        } catch {
            storageError = "无法保存设置：\(error.localizedDescription)"
        }
    }

    func refreshDisplays() {
        displays = NSScreen.screens.enumerated().map { index, screen in
            let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
            let displayID = CGDirectDisplayID(number?.uint32Value ?? 0)
            let id: String
            if let uuid = CGDisplayCreateUUIDFromDisplayID(displayID)?.takeRetainedValue() {
                id = CFUUIDCreateString(nil, uuid) as String
            } else {
                id = "display-\(displayID)"
            }
            return ConnectedDisplay(id: id, name: screen.localizedName, screen: screen, isMain: index == 0)
        }
    }

    func setDisplay(_ id: String, enabled: Bool? = nil, background: Bool? = nil, horizontalInset: Double? = nil, verticalInset: Double? = nil, backgroundColor: ClockColor? = nil) {
        var value = preferences.display(id)
        if let enabled { value.enabled = enabled }
        if let background { value.background = background }
        if let horizontalInset { value.horizontalInset = horizontalInset }
        if let verticalInset { value.verticalInset = verticalInset }
        if let backgroundColor { value.backgroundColor = backgroundColor.normalized() }
        preferences.displays[id] = value
    }

    func refreshLoginStatus() {
        loginEnabled = SMAppService.mainApp.status == .enabled
    }

    func setLoginEnabled(_ enabled: Bool) {
        loginError = nil
        guard Bundle.main.bundleURL.pathExtension == "app" else {
            loginError = "请先通过 scripts/build-app.sh 生成并打开 .app，再设置开机启动。"
            return
        }
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            refreshLoginStatus()
            if SMAppService.mainApp.status == .requiresApproval {
                loginError = "请在系统设置 → 通用 → 登录项中允许 Corner Time。"
            }
        } catch {
            refreshLoginStatus()
            loginError = "无法更新开机启动：\(error.localizedDescription)"
        }
    }

    #if DEBUG
    func diagnosticReloadMatches() -> Bool {
        save()
        return ClockStore(defaults: defaults).preferences == preferences.normalized()
    }
    #endif

    deinit {
        tickTimer?.invalidate()
        systemPreferencesTimer?.invalidate()
        saveWork?.cancel()
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
    }

    func reset() {
        preferences = ClockPreferences()
        save()
    }
}

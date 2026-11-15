import XCTest
@testable import CornerTimeCore

final class ClockModesTests: XCTestCase {
    private let date = ISO8601DateFormatter().date(from: "2026-06-05T09:41:07Z")!
    private let locale = Locale(identifier: "en_US")
    private let timeZone = TimeZone(secondsFromGMT: 0)!

    func testSystemFormatUsesSystemSettingsInsteadOfSavedCustomOptions() {
        var prefs = ClockPreferences()
        prefs.formatMode = .system
        prefs.customFormat = "yyyy"
        prefs.localeIdentifier = "zh_CN"
        prefs.timeZoneIdentifier = "Asia/Shanghai"
        prefs.use24Hour = false
        let system = SystemClockSettings(dateFormat: "EEE HH:mm:ss", locale: locale, timeZone: timeZone, calendar: Calendar(identifier: .gregorian))
        let formatter = ClockFormatter(preferences: prefs, systemSettings: system)
        XCTAssertEqual(formatter.string(from: date), "Fri 09:41:07")
        XCTAssertEqual(formatter.refreshInterval, 1)
        XCTAssertEqual(formatter.systemSettings, system)
    }

    func testSystemClockOptionsProduce12And24HourFormats() {
        var prefs = ClockPreferences()
        prefs.formatMode = .system
        func text(_ system: SystemClockSettings) -> String {
            ClockFormatter(preferences: prefs, systemSettings: system).string(from: date)
        }
        XCTAssertEqual(text(SystemClockSettings(showDate: 2, showWeekday: false, use24Hour: true, showSeconds: true, locale: locale, timeZone: timeZone)), "09:41:07")
        XCTAssertEqual(text(SystemClockSettings(showDate: 2, showWeekday: false, use24Hour: false, showAMPM: true, locale: locale, timeZone: timeZone)), "9:41 AM")
        XCTAssertEqual(text(SystemClockSettings(showDate: 2, showWeekday: false, use24Hour: false, showAMPM: false, locale: locale, timeZone: timeZone)), "9:41")
        let withDate = text(SystemClockSettings(showDate: 1, showWeekday: true, use24Hour: true, locale: locale, timeZone: timeZone))
        XCTAssertTrue(withDate.contains("Fri"))
        XCTAssertTrue(withDate.contains("Jun 5"))
    }

    func testSystemModeLocksLayoutAndRestoresSavedBehaviorOnExit() {
        var prefs = ClockPreferences()
        prefs.corner = .bottomLeft
        prefs.aboveApps = false
        prefs.hideForMenuBar = false
        prefs.displays["builtin"] = DisplayPreferences(horizontalInset: 45, verticalInset: 61)
        prefs.formatMode = .system
        XCTAssertEqual(prefs.effectiveCorner, .topRight)
        XCTAssertTrue(prefs.effectiveAboveApps)
        XCTAssertTrue(prefs.effectiveHideForMenuBar)
        prefs.formatMode = .preset
        XCTAssertEqual(prefs.effectiveCorner, .bottomLeft)
        XCTAssertFalse(prefs.effectiveAboveApps)
        XCTAssertFalse(prefs.effectiveHideForMenuBar)
        XCTAssertEqual(prefs.horizontalInset(for: "builtin"), 45)
        XCTAssertEqual(prefs.verticalInset(for: "builtin"), 61)
    }

    func testDisplayInsetsAreIndependentAndPersist() throws {
        var prefs = ClockPreferences()
        prefs.displays["builtin"] = DisplayPreferences(horizontalInset: 42, verticalInset: 12)
        prefs.displays["external"] = DisplayPreferences(horizontalInset: 70, verticalInset: 34)
        prefs.displays["builtin"]?.horizontalInset = 55
        let restored = try JSONDecoder().decode(ClockPreferences.self, from: JSONEncoder().encode(prefs))
        XCTAssertEqual(restored.horizontalInset(for: "builtin"), 55)
        XCTAssertEqual(restored.verticalInset(for: "builtin"), 12)
        XCTAssertEqual(restored.horizontalInset(for: "external"), 70)
        XCTAssertEqual(restored.verticalInset(for: "external"), 34)
    }

    func testExistingPreferencesKeepFormatAndInsets() throws {
        let data = Data(#"{"useCustomFormat":true,"customFormat":"HH:mm:ss","horizontalInset":54,"verticalInset":11,"displays":{"builtin":{"enabled":true,"background":false},"external":{"enabled":false,"background":true}}}"#.utf8)
        var prefs = try JSONDecoder().decode(ClockPreferences.self, from: data)
        XCTAssertEqual(prefs.formatMode, .custom)
        XCTAssertEqual(prefs.customFormat, "HH:mm:ss")
        XCTAssertEqual(prefs.horizontalInset(for: "builtin"), 54)
        XCTAssertEqual(prefs.horizontalInset(for: "external"), 54)
        prefs.displays["builtin"]?.horizontalInset = 25
        XCTAssertEqual(prefs.horizontalInset(for: "external"), 54)
        XCTAssertEqual(prefs.verticalInset(for: "external"), 11)
        XCTAssertFalse(prefs.display("external").enabled)
        let encoded = try JSONEncoder().encode(prefs)
        XCTAssertEqual(try JSONDecoder().decode(ClockPreferences.self, from: encoded), prefs)
    }

    func testSystemModeSurvivesSaveAndReload() throws {
        var prefs = ClockPreferences()
        prefs.formatMode = .system
        prefs.corner = .bottomRight
        let restored = try JSONDecoder().decode(ClockPreferences.self, from: JSONEncoder().encode(prefs))
        XCTAssertEqual(restored.formatMode, .system)
        XCTAssertEqual(restored.effectiveCorner, .topRight)
        XCTAssertEqual(restored.corner, .bottomRight)
    }

    func testSystemClockAlignmentAndMenuAvoidanceArePerScreen() {
        let builtin = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let external = CGRect(x: -382, y: 982, width: 1920, height: 1080)
        let size = CGSize(width: 158, height: 20)
        let builtinClock = ClockPlacement.systemFrame(screen: builtin, size: size, menuBarHeight: 33)
        let externalClock = ClockPlacement.systemFrame(screen: external, size: size, menuBarHeight: 30)
        XCTAssertEqual(builtinClock.maxX, builtin.maxX - 12)
        XCTAssertEqual(builtinClock.midY, builtin.maxY - 16.5, accuracy: 0.5)
        XCTAssertEqual(externalClock.maxX, external.maxX - 12)
        XCTAssertEqual(externalClock.midY, external.maxY - 15, accuracy: 0.5)
        let bar = CGRect(x: 0, y: 949, width: 1512, height: 33)
        let pointer = CGPoint(x: 500, y: 500)
        func hidden(_ clock: CGRect, _ screen: CGRect, bars: [CGRect]) -> Bool {
            ClockVisibility.shouldHide(clock: clock, screen: screen, pointer: pointer, corner: .topRight, hideForMenuBar: true, hideOnHover: false, menuBarRects: bars)
        }
        XCTAssertTrue(hidden(builtinClock, builtin, bars: [bar]))
        XCTAssertFalse(hidden(externalClock, external, bars: [bar]))
        XCTAssertFalse(hidden(builtinClock, builtin, bars: []))
        XCTAssertFalse(hidden(builtinClock, builtin, bars: [bar.offsetBy(dx: 0, dy: 33)]))
    }

    func testDisplayInsetsNormalizeWithoutChangingOtherDisplay() {
        var prefs = ClockPreferences()
        prefs.displays["builtin"] = DisplayPreferences(horizontalInset: .infinity, verticalInset: -12)
        prefs.displays["external"] = DisplayPreferences(horizontalInset: 24, verticalInset: 39)
        let normalized = prefs.normalized()
        XCTAssertEqual(normalized.horizontalInset(for: "builtin"), 18)
        XCTAssertEqual(normalized.verticalInset(for: "builtin"), 0)
        XCTAssertEqual(normalized.horizontalInset(for: "external"), 24)
        XCTAssertEqual(normalized.verticalInset(for: "external"), 39)
    }
}

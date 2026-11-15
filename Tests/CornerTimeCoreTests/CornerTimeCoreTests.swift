import XCTest
@testable import CornerTimeCore

final class CornerTimeCoreTests: XCTestCase {
    private let date = ISO8601DateFormatter().date(from: "2026-06-05T09:41:07Z")!

    private func preferences() -> ClockPreferences {
        var prefs = ClockPreferences()
        prefs.localeIdentifier = "en_US"
        prefs.timeZoneIdentifier = "Etc/UTC"
        prefs.dateStyle = .none
        return prefs
    }

    func test24HourAndSeconds() {
        var prefs = preferences()
        XCTAssertEqual(ClockFormatter(preferences: prefs).string(from: date), "09:41")
        XCTAssertEqual(prefs.refreshInterval, 60)
        prefs.showSeconds = true
        XCTAssertEqual(ClockFormatter(preferences: prefs).string(from: date), "09:41:07")
        XCTAssertEqual(prefs.refreshInterval, 1)
    }

    func test12HourAndTimeZone() {
        var prefs = preferences()
        prefs.use24Hour = false
        prefs.timeZoneIdentifier = "Asia/Shanghai"
        XCTAssertEqual(ClockFormatter(preferences: prefs).string(from: date), "5:41 PM")
    }

    func testCustomFormatAndEmptyFallback() {
        var prefs = preferences()
        prefs.useCustomFormat = true
        prefs.customFormat = "yyyy-MM-dd 'at' HH:mm:ss"
        XCTAssertEqual(ClockFormatter(preferences: prefs).string(from: date), "2026-06-05 at 09:41:07")
        XCTAssertEqual(prefs.refreshInterval, 1)
        prefs.customFormat = "  "
        XCTAssertEqual(ClockFormatter(preferences: prefs).string(from: date), "09:41")
        XCTAssertEqual(prefs.refreshInterval, 60)
    }

    func testSecondsDetectionRespectsQuotedLiterals() {
        XCTAssertFalse(ClockFormatter.containsSeconds(in: "HH:mm 'seconds'"))
        XCTAssertTrue(ClockFormatter.containsSeconds(in: "HH:mm:ss"))
        XCTAssertTrue(ClockFormatter.containsSeconds(in: "HH:mm ''ss''"))
        XCTAssertFalse(ClockFormatter.containsSeconds(in: "'it''s' HH:mm"))
        XCTAssertTrue(ClockFormatter.containsSeconds(in: "A"))
    }

    func testLocalizedDate() {
        var prefs = preferences()
        prefs.localeIdentifier = "zh_CN"
        prefs.dateStyle = .weekday
        let text = ClockFormatter(preferences: prefs).string(from: date)
        XCTAssertTrue(text.contains("6月5日"), text)
        XCTAssertTrue(text.contains("周五") || text.contains("星期五"), text)
        XCTAssertTrue(text.contains("09:41"), text)
    }

    func testNextTickAlignsToWallClock() {
        let now = Date(timeIntervalSince1970: 125.25)
        XCTAssertEqual(ClockFormatter.delayToNextTick(now: now, interval: 60), 54.76, accuracy: 0.001)
        XCTAssertEqual(ClockFormatter.delayToNextTick(now: now, interval: 1), 0.76, accuracy: 0.001)
    }

    func testPlacementOnNegativeOriginMonitor() {
        let screen = CGRect(x: -1920, y: -200, width: 1920, height: 1080)
        let size = CGSize(width: 140, height: 22)
        XCTAssertEqual(ClockPlacement.frame(screen: screen, size: size, corner: .topRight, horizontalInset: 18, verticalInset: 8), CGRect(x: -158, y: 850, width: 140, height: 22))
        XCTAssertEqual(ClockPlacement.frame(screen: screen, size: size, corner: .bottomLeft, horizontalInset: 18, verticalInset: 8), CGRect(x: -1902, y: -192, width: 140, height: 22))
    }

    func testNotchedDisplayClockAvoidsPersistentMenuBar() {
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        let size = CGSize(width: 158, height: 20)
        let menuBar = CGRect(x: 0, y: 949, width: 1512, height: 33)
        let pointer = CGPoint(x: 527, y: 488)
        for corner in [ClockCorner.topLeft, .topRight] {
            let frame = ClockPlacement.frame(screen: screen, size: size, corner: corner, horizontalInset: 18, verticalInset: 8, topSafeInset: 32)
            XCTAssertEqual(frame.maxY, 942)
            XCTAssertFalse(frame.intersects(menuBar))
            XCTAssertFalse(ClockVisibility.shouldHide(clock: frame, screen: screen, pointer: pointer, corner: corner, hideForMenuBar: true, hideOnHover: true, menuBarRects: [menuBar]))
        }
        let bottom = ClockPlacement.frame(screen: screen, size: size, corner: .bottomRight, horizontalInset: 18, verticalInset: 8, topSafeInset: 32)
        XCTAssertEqual(bottom.minY, 8)
    }

    func testSafeAreaClampsOversizedClockAndInvalidInsets() {
        let screen = CGRect(x: -382, y: 982, width: 1920, height: 1080)
        let oversized = ClockPlacement.frame(screen: screen, size: CGSize(width: 3000, height: 2000), corner: .topRight, horizontalInset: 0, verticalInset: 0, topSafeInset: 32)
        XCTAssertTrue(screen.contains(oversized))
        XCTAssertEqual(oversized.maxY, screen.maxY - 32)
        for inset in [CGFloat.infinity, .nan, -32] {
            let frame = ClockPlacement.frame(screen: screen, size: CGSize(width: 158, height: 20), corner: .topRight, horizontalInset: 18, verticalInset: 8, topSafeInset: inset)
            XCTAssertEqual(frame.maxY, screen.maxY - 8)
        }
    }

    func testOversizedClockStaysWithinScreen() {
        let screen = CGRect(x: 0, y: 0, width: 200, height: 100)
        let frame = ClockPlacement.frame(screen: screen, size: CGSize(width: 500, height: 200), corner: .topRight, horizontalInset: 160, verticalInset: 160)
        XCTAssertEqual(frame, screen)
    }

    func testPreferencesAndPerDisplaySettingsRoundTrip() throws {
        var prefs = preferences()
        prefs.displays["external-uuid"] = DisplayPreferences(enabled: false, background: true)
        prefs.corner = .bottomRight
        prefs.font = .rounded
        let decoded = try JSONDecoder().decode(ClockPreferences.self, from: JSONEncoder().encode(prefs))
        XCTAssertEqual(decoded, prefs)
        XCTAssertEqual(decoded.display("external-uuid"), DisplayPreferences(enabled: false, background: true))
        XCTAssertEqual(decoded.display("new-screen"), DisplayPreferences())
    }

    func testMenuBarAndPointerAvoidance() {
        let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let clock = CGRect(x: 1280, y: 870, width: 140, height: 22)
        let menuBar = CGRect(x: 0, y: 870, width: 1440, height: 30)
        func hidden(_ pointer: CGPoint, corner: ClockCorner = .topRight, menu: Bool = true, hover: Bool = true, bars: [CGRect] = []) -> Bool {
            ClockVisibility.shouldHide(clock: clock, screen: screen, pointer: pointer, corner: corner, hideForMenuBar: menu, hideOnHover: hover, menuBarRects: bars)
        }
        XCTAssertFalse(hidden(CGPoint(x: 700, y: 500)))
        XCTAssertTrue(hidden(CGPoint(x: 700, y: 899)))
        XCTAssertTrue(hidden(CGPoint(x: 700, y: 500), bars: [menuBar]))
        XCTAssertTrue(hidden(CGPoint(x: 1300, y: 880)))
        XCTAssertFalse(hidden(CGPoint(x: 1300, y: 880), menu: false, hover: false))
        XCTAssertFalse(hidden(CGPoint(x: 700, y: 899), corner: .bottomRight, bars: [menuBar]))
        XCTAssertFalse(hidden(CGPoint(x: 1500, y: 899)))
        let otherDisplayBar = CGRect(x: -1920, y: 870, width: 1920, height: 30)
        XCTAssertFalse(hidden(CGPoint(x: 700, y: 500), bars: [otherDisplayBar]))
    }

    func testNormalizeOutOfRangeValues() {
        var prefs = preferences()
        prefs.fontSize = -20
        prefs.opacity = 5
        prefs.horizontalInset = .infinity
        prefs.verticalInset = -1
        let normalized = prefs.normalized()
        XCTAssertEqual(normalized.fontSize, 10)
        XCTAssertEqual(normalized.opacity, 1)
        XCTAssertEqual(normalized.horizontalInset, 18)
        XCTAssertEqual(normalized.verticalInset, 0)
    }
}

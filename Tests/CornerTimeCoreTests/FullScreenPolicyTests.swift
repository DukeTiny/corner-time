import XCTest
@testable import CornerTimeCore

final class FullScreenPolicyTests: XCTestCase {
    func testDesktopIsHiddenForEveryFormatEvenWithoutAvoidance() {
        for mode in ClockFormatMode.allCases {
            var prefs = ClockPreferences()
            prefs.formatMode = mode
            prefs.hideForMenuBar = false
            prefs.hideOnHover = false
            XCTAssertTrue(ClockVisibility.shouldHideForContext(isFullScreen: false, applicationIdentifiers: ["com.apple.Safari"], excludedApplications: prefs.excludedApplications))
        }
    }

    func testExclusionsApplyToTheFullscreenAppsOnThisDisplayIncludingSplitView() {
        let excluded = [ExcludedApplication(bundleIdentifier: "com.apple.Safari", name: "Safari")]
        XCTAssertFalse(ClockVisibility.shouldHideForContext(isFullScreen: true, applicationIdentifiers: ["com.apple.Terminal"], excludedApplications: excluded))
        XCTAssertTrue(ClockVisibility.shouldHideForContext(isFullScreen: true, applicationIdentifiers: ["com.apple.Safari"], excludedApplications: excluded))
        XCTAssertTrue(ClockVisibility.shouldHideForContext(isFullScreen: true, applicationIdentifiers: ["com.apple.Terminal", "com.apple.Safari"], excludedApplications: excluded))
        XCTAssertFalse(ClockVisibility.shouldHideForContext(isFullScreen: true, applicationIdentifiers: ["com.apple.Terminal"], excludedApplications: []))
    }

    func testOldPreferencesAndNewShadowExclusionsRoundTrip() throws {
        var prefs = try JSONDecoder().decode(ClockPreferences.self, from: Data(#"{"fontSize":18,"tint":"mint"}"#.utf8))
        XCTAssertEqual(prefs.shadow, ClockShadow())
        XCTAssertTrue(prefs.excludedApplications.isEmpty)
        prefs.shadow.radius = 12
        prefs.shadow.horizontalOffset = -6
        prefs.shadow.verticalOffset = 8
        prefs.shadow.opacity = 0.7
        prefs.shadow.color = ClockColor(red: 0.1, green: 0.2, blue: 0.5)
        prefs.excludedApplications = [ExcludedApplication(bundleIdentifier: "org.example.Player", name: "播放器")]
        let reloaded = try JSONDecoder().decode(ClockPreferences.self, from: JSONEncoder().encode(prefs.normalized()))
        XCTAssertEqual(reloaded, prefs)
        prefs.shadow.enabled = false
        XCTAssertEqual(prefs.shadow.padding, 0)
        XCTAssertEqual(prefs.shadow.radius, 12)
    }

    func testShadowPaddingCoversBlurAndOffsetsAndNormalizesInvalidValues() throws {
        var shadow = ClockShadow()
        shadow.radius = 20
        shadow.horizontalOffset = -20
        shadow.verticalOffset = 20
        XCTAssertGreaterThanOrEqual(shadow.padding, 80)
        shadow.opacity = 0
        XCTAssertEqual(shadow.padding, 0)
        shadow.radius = .infinity
        shadow.opacity = .nan
        shadow.horizontalOffset = -.infinity
        shadow.verticalOffset = 100
        let normalized = shadow.normalized()
        XCTAssertEqual(normalized.radius, 1.5)
        XCTAssertEqual(normalized.opacity, 0.45)
        XCTAssertEqual(normalized.horizontalOffset, 0)
        XCTAssertEqual(normalized.verticalOffset, 20)
        XCTAssertNoThrow(try JSONEncoder().encode(normalized))
    }

    func testExclusionsNormalizeDuplicatesWithoutLosingSavedNames() {
        var prefs = ClockPreferences()
        prefs.excludedApplications = [
            ExcludedApplication(bundleIdentifier: " com.apple.Safari ", name: " Safari "),
            ExcludedApplication(bundleIdentifier: "com.apple.Safari", name: "Duplicate"),
            ExcludedApplication(bundleIdentifier: " ", name: "Invalid"),
            ExcludedApplication(bundleIdentifier: "org.example.Player", name: " ")
        ]
        XCTAssertEqual(prefs.normalized().excludedApplications, [
            ExcludedApplication(bundleIdentifier: "com.apple.Safari", name: "Safari"),
            ExcludedApplication(bundleIdentifier: "org.example.Player", name: "org.example.Player")
        ])
    }
}

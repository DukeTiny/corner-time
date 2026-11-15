import XCTest
@testable import CornerTimeCore

final class ClockAppearanceTests: XCTestCase {
    func testExistingAppearanceDecodesWithoutChangingColorsOrDisplaySettings() throws {
        let data = Data(#"{"font":"rounded","weight":"bold","fontSize":17,"tint":"black","opacity":0.8,"displays":{"builtin":{"enabled":true,"background":true,"horizontalInset":40},"external":{"enabled":false,"background":false}}}"#.utf8)
        let prefs = try JSONDecoder().decode(ClockPreferences.self, from: data)
        XCTAssertNil(prefs.installedFontName)
        XCTAssertNil(prefs.customTextColor)
        XCTAssertEqual(prefs.font, .rounded)
        XCTAssertEqual(prefs.textRGBA, ClockColor(red: 0.08, green: 0.08, blue: 0.08))
        XCTAssertEqual(prefs.backgroundRGBA(for: "builtin"), ClockColor(red: 1, green: 1, blue: 1, alpha: 0.82))
        XCTAssertEqual(prefs.horizontalInset(for: "builtin"), 40)
        XCTAssertFalse(prefs.display("external").enabled)
        XCTAssertEqual(prefs, try JSONDecoder().decode(ClockPreferences.self, from: JSONEncoder().encode(prefs)))
    }

    func testInstalledFontAndIndependentBackgroundColorsSurviveModeSwitchAndReload() throws {
        var prefs = ClockPreferences()
        prefs.installedFontName = "Georgia-Bold"
        prefs.customTextColor = ClockColor(red: 0.9, green: 0.25, blue: 0.6)
        let builtinColor = ClockColor(red: 0.2, green: 0.1, blue: 0.4, alpha: 0.7)
        let externalColor = ClockColor(red: 0.1, green: 0.3, blue: 0.2, alpha: 0.4)
        prefs.displays["builtin"] = DisplayPreferences(background: true, backgroundColor: builtinColor)
        prefs.displays["external"] = DisplayPreferences(background: true, backgroundColor: externalColor)
        prefs.formatMode = .system
        let loaded = try JSONDecoder().decode(ClockPreferences.self, from: JSONEncoder().encode(prefs))
        XCTAssertEqual(loaded.installedFontName, "Georgia-Bold")
        XCTAssertEqual(loaded.textRGBA, prefs.customTextColor)
        XCTAssertEqual(loaded.backgroundRGBA(for: "builtin"), builtinColor)
        XCTAssertEqual(loaded.backgroundRGBA(for: "external"), externalColor)
        prefs = loaded
        prefs.formatMode = .custom
        prefs.displays["builtin"]?.background = false
        XCTAssertEqual(prefs.installedFontName, "Georgia-Bold")
        XCTAssertEqual(prefs.backgroundRGBA(for: "builtin"), builtinColor)
        prefs.displays["builtin"]?.backgroundColor = nil
        XCTAssertEqual(prefs.backgroundRGBA(for: "external"), externalColor)
        XCTAssertEqual(prefs.backgroundRGBA(for: "builtin"), ClockColor(red: 0, green: 0, blue: 0, alpha: 0.55))
    }

    func testInvalidColorComponentsNormalizeBeforeSaving() throws {
        var prefs = ClockPreferences()
        prefs.installedFontName = " \n "
        prefs.customTextColor = ClockColor(red: .nan, green: -1, blue: 3, alpha: .infinity)
        prefs.displays["builtin"] = DisplayPreferences(backgroundColor: ClockColor(red: 2, green: 0.4, blue: -.infinity, alpha: -1))
        let value = prefs.normalized()
        XCTAssertNil(value.installedFontName)
        XCTAssertEqual(value.textRGBA, ClockColor(red: 0, green: 0, blue: 1, alpha: 1))
        XCTAssertEqual(value.backgroundRGBA(for: "builtin"), ClockColor(red: 1, green: 0.4, blue: 0, alpha: 0))
        XCTAssertNoThrow(try JSONEncoder().encode(value))
    }
}

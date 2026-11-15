import Foundation
import XCTest
@testable import CornerTimeCore

final class ApplicationPositionTests: XCTestCase {
    func testOverridesAreIndependentByApplicationAndDisplay() throws {
        var preferences = ClockPreferences()
        preferences.displays["internal"] = DisplayPreferences(horizontalInset: 25, verticalInset: 14)
        let internalVideo = ClockPosition(corner: .bottomLeft, horizontalInset: 40, verticalInset: 22)
        let externalVideo = ClockPosition(corner: .topLeft, horizontalInset: 60, verticalInset: 12)
        let internalEditor = ClockPosition(corner: .bottomRight, horizontalInset: 50, verticalInset: 33)
        preferences.applicationPositions = [
            "internal": [
                "com.example.video": ApplicationClockPosition(name: "Video", position: internalVideo),
                "com.example.editor": ApplicationClockPosition(name: "Editor", position: internalEditor)
            ],
            "external": ["com.example.video": ApplicationClockPosition(name: "Video", position: externalVideo)]
        ]
        let data = try JSONEncoder().encode(preferences.normalized())
        var saved = try JSONDecoder().decode(ClockPreferences.self, from: data)
        XCTAssertEqual(saved, preferences)
        XCTAssertEqual(saved.position(for: "internal", applicationID: "com.example.video"), internalVideo)
        XCTAssertEqual(saved.position(for: "external", applicationID: "com.example.video"), externalVideo)
        XCTAssertEqual(saved.position(for: "internal", applicationID: "com.example.editor"), internalEditor)
        XCTAssertEqual(saved.position(for: "external", applicationID: "com.example.editor"), saved.position(for: "external"))
        XCTAssertEqual(saved.position(for: "internal", applicationID: nil), ClockPosition(corner: .topRight, horizontalInset: 25, verticalInset: 14))

        saved.applicationPositions["internal"]?["com.example.video"] = nil
        XCTAssertEqual(saved.position(for: "internal", applicationID: "com.example.video"), saved.position(for: "internal"))
        XCTAssertEqual(saved.position(for: "external", applicationID: "com.example.video"), externalVideo)
    }

    func testSystemFormatIgnoresOverrideAndSwitchingBackRestoresIt() {
        var preferences = ClockPreferences()
        let position = ClockPosition(corner: .bottomRight, horizontalInset: 70, verticalInset: 40)
        preferences.applicationPositions["display"] = ["com.example.video": ApplicationClockPosition(name: "Video", position: position)]
        preferences.formatMode = .system
        XCTAssertEqual(preferences.position(for: "display", applicationID: "com.example.video"), preferences.position(for: "display"))
        XCTAssertEqual(preferences.position(for: "display").corner, .topRight)
        for mode in [ClockFormatMode.preset, .custom] {
            preferences.formatMode = mode
            XCTAssertEqual(preferences.position(for: "display", applicationID: "com.example.video"), position)
        }
    }

    func testOldPreferencesStillUseTheirCornerAndDisplayInsets() throws {
        let data = Data(#"{"corner":"bottomLeft","horizontalInset":44,"verticalInset":19,"displays":{"external":{"enabled":true,"background":false,"verticalInset":33}}}"#.utf8)
        let preferences = try JSONDecoder().decode(ClockPreferences.self, from: data)
        XCTAssertTrue(preferences.applicationPositions.isEmpty)
        XCTAssertEqual(preferences.position(for: "external", applicationID: "com.example.video"), ClockPosition(corner: .bottomLeft, horizontalInset: 44, verticalInset: 33))
        XCTAssertEqual(preferences.position(for: "internal"), ClockPosition(corner: .bottomLeft, horizontalInset: 44, verticalInset: 19))
    }

    func testOverrideInsetsNormalizeUsingTheDisplayFallback() {
        var preferences = ClockPreferences()
        preferences.displays["display"] = DisplayPreferences(verticalInset: 19)
        preferences.applicationPositions["display"] = [
            "com.example.video": ApplicationClockPosition(name: "Video", position: ClockPosition(corner: .bottomRight, horizontalInset: 200, verticalInset: .nan))
        ]
        XCTAssertEqual(preferences.normalized().position(for: "display", applicationID: "com.example.video"), ClockPosition(corner: .bottomRight, horizontalInset: 160, verticalInset: 19))
    }
}

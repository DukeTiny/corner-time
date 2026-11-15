import Foundation

public struct ClockShadow: Codable, Equatable {
    public var enabled = true
    public var color = ClockColor(red: 0, green: 0, blue: 0)
    public var opacity = 0.45
    public var radius = 1.5
    public var horizontalOffset = 0.0
    public var verticalOffset = 1.0

    public init() {}

    public var padding: Double {
        let value = normalized()
        guard value.enabled, value.opacity > 0 else { return 0 }
        return ceil(value.radius * 3 + max(abs(value.horizontalOffset), abs(value.verticalOffset))) + 1
    }

    public func normalized() -> ClockShadow {
        var value = self
        value.color = color.normalized()
        value.opacity = opacity.isFinite ? min(max(opacity, 0), 1) : 0.45
        value.radius = radius.isFinite ? min(max(radius, 0), 20) : 1.5
        value.horizontalOffset = horizontalOffset.isFinite ? min(max(horizontalOffset, -20), 20) : 0
        value.verticalOffset = verticalOffset.isFinite ? min(max(verticalOffset, -20), 20) : 1
        return value
    }
}

public struct ExcludedApplication: Codable, Equatable, Identifiable {
    public let bundleIdentifier: String
    public var name: String
    public var id: String { bundleIdentifier }

    public init(bundleIdentifier: String, name: String) {
        self.bundleIdentifier = bundleIdentifier
        self.name = name
    }
}

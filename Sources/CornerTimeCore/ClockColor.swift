import Foundation

public struct ClockColor: Codable, Equatable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    public func normalized() -> ClockColor {
        func channel(_ value: Double, fallback: Double = 0) -> Double {
            value.isFinite ? min(max(value, 0), 1) : fallback
        }
        return ClockColor(red: channel(red), green: channel(green), blue: channel(blue), alpha: channel(alpha, fallback: 1))
    }
}

extension ClockTint {
    public var color: ClockColor {
        switch self {
        case .white: return ClockColor(red: 1, green: 1, blue: 1)
        case .black: return ClockColor(red: 0.08, green: 0.08, blue: 0.08)
        case .mint: return ClockColor(red: 0.65, green: 0.96, blue: 0.84)
        case .amber: return ClockColor(red: 1, green: 0.85, blue: 0.55)
        }
    }
}

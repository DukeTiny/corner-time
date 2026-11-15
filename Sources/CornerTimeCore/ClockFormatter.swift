import Foundation

public final class ClockFormatter {
    private let formatter = DateFormatter()
    public let systemSettings: SystemClockSettings?
    public let refreshInterval: TimeInterval

    public init(preferences: ClockPreferences, systemSettings: SystemClockSettings? = nil) {
        let system = preferences.followsSystemFormat ? (systemSettings ?? .current()) : nil
        self.systemSettings = system
        let format = system?.dateFormat ?? preferences.effectiveFormat
        refreshInterval = Self.containsSeconds(in: format) ? 1 : 60
        formatter.locale = system?.locale ?? preferences.displayLocale
        formatter.timeZone = system?.timeZone ?? preferences.displayTimeZone
        formatter.calendar = system?.calendar ?? Calendar(identifier: .gregorian)
        formatter.dateFormat = format
    }

    public func string(from date: Date) -> String {
        String(formatter.string(from: date).prefix(180))
    }

    public static func containsSeconds(in format: String) -> Bool {
        let characters = Array(format)
        var quoted = false
        var index = 0
        while index < characters.count {
            if characters[index] == "'" {
                if index + 1 < characters.count && characters[index + 1] == "'" {
                    index += 2
                    continue
                }
                quoted.toggle()
            } else if !quoted && "sSA".contains(characters[index]) {
                return true
            }
            index += 1
        }
        return false
    }

    public static func delayToNextTick(now: Date, interval: TimeInterval) -> TimeInterval {
        let remainder = now.timeIntervalSince1970.truncatingRemainder(dividingBy: interval)
        return max(0.02, interval - remainder + 0.01)
    }
}

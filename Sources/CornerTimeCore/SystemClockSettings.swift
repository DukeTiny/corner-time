import Foundation
import CoreFoundation

public struct SystemClockSettings: Equatable {
    public let dateFormat: String
    public let locale: Locale
    public let timeZone: TimeZone
    public let calendar: Calendar

    public init(dateFormat: String? = nil, showDate: Int = 0, showWeekday: Bool = true, use24Hour: Bool? = nil, showSeconds: Bool = false, showAMPM: Bool = true, locale: Locale = .current, timeZone: TimeZone = .current, calendar: Calendar = .current) {
        self.locale = locale
        self.timeZone = timeZone
        self.calendar = calendar
        if let dateFormat, !dateFormat.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            self.dateFormat = String(dateFormat.prefix(256))
            return
        }
        let localTime = DateFormatter.dateFormat(fromTemplate: "jmm", options: 0, locale: locale) ?? "HH:mm"
        let is24Hour = use24Hour ?? localTime.contains("H")
        let time = (is24Hour ? "HH:mm" : "h:mm") + (showSeconds ? ":ss" : "") + (!is24Hour && showAMPM ? " a" : "")
        let template = (showWeekday ? "EEE" : "") + (showDate == 2 ? "" : "MMMd")
        let date = template.isEmpty ? "" : (DateFormatter.dateFormat(fromTemplate: template, options: 0, locale: locale) ?? "MMM d")
        self.dateFormat = date.isEmpty ? time : date + " " + time
    }

    public static func current() -> SystemClockSettings {
        let domain = "com.apple.menuextra.clock" as CFString
        CFPreferencesAppSynchronize(domain)
        func read(_ key: String) -> Any? { CFPreferencesCopyAppValue(key as CFString, domain) }
        func global(_ key: String) -> Bool? {
            (CFPreferencesCopyValue(key as CFString, kCFPreferencesAnyApplication, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? NSNumber)?.boolValue
        }
        let use24Hour: Bool?
        if global("AppleICUForce12HourTime") == true { use24Hour = false }
        else if global("AppleICUForce24HourTime") == true { use24Hour = true }
        else { use24Hour = (read("Show24Hour") as? NSNumber)?.boolValue }
        return SystemClockSettings(
            dateFormat: read("DateFormat") as? String,
            showDate: (read("ShowDate") as? NSNumber)?.intValue ?? 0,
            showWeekday: (read("ShowDayOfWeek") as? NSNumber)?.boolValue ?? true,
            use24Hour: use24Hour,
            showSeconds: (read("ShowSeconds") as? NSNumber)?.boolValue ?? false,
            showAMPM: (read("ShowAMPM") as? NSNumber)?.boolValue ?? true
        )
    }
}

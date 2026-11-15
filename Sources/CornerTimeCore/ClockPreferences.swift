import Foundation

public enum ClockCorner: String, Codable, CaseIterable, Identifiable {
    case topLeft, topRight, bottomLeft, bottomRight
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .topLeft: return "左上角"
        case .topRight: return "右上角"
        case .bottomLeft: return "左下角"
        case .bottomRight: return "右下角"
        }
    }
    public var isTop: Bool { self == .topLeft || self == .topRight }
    public var isRight: Bool { self == .topRight || self == .bottomRight }
}

public enum ClockFont: String, Codable, CaseIterable, Identifiable {
    case standard, monospaced, rounded
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .standard: return "SF Pro"
        case .monospaced: return "SF Mono"
        case .rounded: return "SF Rounded"
        }
    }
}

public enum ClockWeight: String, Codable, CaseIterable, Identifiable {
    case regular, medium, semibold, bold
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .regular: return "常规"
        case .medium: return "中等"
        case .semibold: return "半粗"
        case .bold: return "粗体"
        }
    }
}

public enum ClockDateStyle: String, Codable, CaseIterable, Identifiable {
    case none, monthDay, weekday, full
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .none: return "仅时间"
        case .monthDay: return "月、日"
        case .weekday: return "星期、月、日"
        case .full: return "年、月、日、星期"
        }
    }
}

public enum ClockTint: String, Codable, CaseIterable, Identifiable {
    case white, black, mint, amber
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .white: return "白色"
        case .black: return "黑色"
        case .mint: return "薄荷绿"
        case .amber: return "暖黄色"
        }
    }
}

public enum ClockFormatMode: String, Codable, CaseIterable, Identifiable {
    case system, preset, custom
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .system: return "跟随系统"
        case .preset: return "预设格式"
        case .custom: return "自定义格式"
        }
    }
}

public struct DisplayPreferences: Codable, Equatable {
    public var enabled: Bool
    public var background: Bool
    public var horizontalInset: Double?
    public var verticalInset: Double?
    public var backgroundColor: ClockColor?
    public init(enabled: Bool = true, background: Bool = false, horizontalInset: Double? = nil, verticalInset: Double? = nil, backgroundColor: ClockColor? = nil) {
        self.enabled = enabled
        self.background = background
        self.horizontalInset = horizontalInset
        self.verticalInset = verticalInset
        self.backgroundColor = backgroundColor
    }
}

public struct ClockPreferences: Codable, Equatable {
    public var isEnabled = true
    public var aboveApps = true
    public var hideForMenuBar = true
    public var hideOnHover = true
    public var shadow = ClockShadow()
    public var excludedApplications: [ExcludedApplication] = []
    public var use24Hour = true
    public var showSeconds = false
    public var dateStyle: ClockDateStyle = .weekday
    public var formatMode: ClockFormatMode = .preset
    public var useCustomFormat: Bool {
        get { formatMode == .custom }
        set {
            if newValue { formatMode = .custom }
            else if formatMode == .custom { formatMode = .preset }
        }
    }
    public var customFormat = "EEE MMM d HH:mm"
    public var localeIdentifier = "system"
    public var timeZoneIdentifier = "system"
    public var font: ClockFont = .standard
    public var installedFontName: String?
    public var weight: ClockWeight = .medium
    public var fontSize = 13.0
    public var tint: ClockTint = .white
    public var customTextColor: ClockColor?
    public var opacity = 1.0
    public var corner: ClockCorner = .topRight
    public var horizontalInset = 18.0
    public var verticalInset = 8.0
    public var displays: [String: DisplayPreferences] = [:]
    public var applicationPositions: [String: [String: ApplicationClockPosition]] = [:]

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case isEnabled, aboveApps, hideForMenuBar, hideOnHover, shadow, excludedApplications, use24Hour, showSeconds, dateStyle
        case formatMode, customFormat, localeIdentifier, timeZoneIdentifier, font, installedFontName, weight, fontSize
        case tint, customTextColor, opacity, corner, horizontalInset, verticalInset, displays, applicationPositions
    }
    private enum LegacyKeys: String, CodingKey { case useCustomFormat }

    public init(from decoder: Decoder) throws {
        self.init()
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let legacy = try decoder.container(keyedBy: LegacyKeys.self)
        isEnabled = try values.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? isEnabled
        aboveApps = try values.decodeIfPresent(Bool.self, forKey: .aboveApps) ?? aboveApps
        hideForMenuBar = try values.decodeIfPresent(Bool.self, forKey: .hideForMenuBar) ?? hideForMenuBar
        hideOnHover = try values.decodeIfPresent(Bool.self, forKey: .hideOnHover) ?? hideOnHover
        shadow = try values.decodeIfPresent(ClockShadow.self, forKey: .shadow) ?? shadow
        excludedApplications = try values.decodeIfPresent([ExcludedApplication].self, forKey: .excludedApplications) ?? []
        use24Hour = try values.decodeIfPresent(Bool.self, forKey: .use24Hour) ?? use24Hour
        showSeconds = try values.decodeIfPresent(Bool.self, forKey: .showSeconds) ?? showSeconds
        dateStyle = try values.decodeIfPresent(ClockDateStyle.self, forKey: .dateStyle) ?? dateStyle
        formatMode = try values.decodeIfPresent(ClockFormatMode.self, forKey: .formatMode)
            ?? ((try legacy.decodeIfPresent(Bool.self, forKey: .useCustomFormat) ?? false) ? .custom : .preset)
        customFormat = try values.decodeIfPresent(String.self, forKey: .customFormat) ?? customFormat
        localeIdentifier = try values.decodeIfPresent(String.self, forKey: .localeIdentifier) ?? localeIdentifier
        timeZoneIdentifier = try values.decodeIfPresent(String.self, forKey: .timeZoneIdentifier) ?? timeZoneIdentifier
        font = try values.decodeIfPresent(ClockFont.self, forKey: .font) ?? font
        installedFontName = try values.decodeIfPresent(String.self, forKey: .installedFontName)
        weight = try values.decodeIfPresent(ClockWeight.self, forKey: .weight) ?? weight
        fontSize = try values.decodeIfPresent(Double.self, forKey: .fontSize) ?? fontSize
        tint = try values.decodeIfPresent(ClockTint.self, forKey: .tint) ?? tint
        customTextColor = try values.decodeIfPresent(ClockColor.self, forKey: .customTextColor)
        opacity = try values.decodeIfPresent(Double.self, forKey: .opacity) ?? opacity
        corner = try values.decodeIfPresent(ClockCorner.self, forKey: .corner) ?? corner
        horizontalInset = try values.decodeIfPresent(Double.self, forKey: .horizontalInset) ?? horizontalInset
        verticalInset = try values.decodeIfPresent(Double.self, forKey: .verticalInset) ?? verticalInset
        displays = try values.decodeIfPresent([String: DisplayPreferences].self, forKey: .displays) ?? displays
        applicationPositions = try values.decodeIfPresent([String: [String: ApplicationClockPosition]].self, forKey: .applicationPositions) ?? [:]
    }

    public var followsSystemFormat: Bool { formatMode == .system }
    public var effectiveCorner: ClockCorner { followsSystemFormat ? .topRight : corner }
    public var effectiveAboveApps: Bool { followsSystemFormat || aboveApps }
    public var effectiveHideForMenuBar: Bool { followsSystemFormat || hideForMenuBar }
    public var textRGBA: ClockColor { (customTextColor ?? tint.color).normalized() }

    public func backgroundRGBA(for displayID: String) -> ClockColor {
        (display(displayID).backgroundColor ?? (tint == .black
            ? ClockColor(red: 1, green: 1, blue: 1, alpha: 0.82)
            : ClockColor(red: 0, green: 0, blue: 0, alpha: 0.55))).normalized()
    }

    public func horizontalInset(for displayID: String) -> Double {
        display(displayID).horizontalInset ?? horizontalInset
    }

    public func verticalInset(for displayID: String) -> Double {
        display(displayID).verticalInset ?? verticalInset
    }

    public func position(for displayID: String, applicationID: String? = nil) -> ClockPosition {
        if followsSystemFormat { return ClockPosition(corner: .topRight, horizontalInset: ClockPlacement.systemHorizontalInset, verticalInset: 0) }
        if let applicationID, let override = applicationPositions[displayID]?[applicationID] {
            return override.position
        }
        return defaultPosition(for: displayID)
    }

    private func defaultPosition(for displayID: String) -> ClockPosition {
        ClockPosition(corner: corner, horizontalInset: horizontalInset(for: displayID), verticalInset: verticalInset(for: displayID))
    }

    public var displayLocale: Locale {
        followsSystemFormat || localeIdentifier == "system" ? .autoupdatingCurrent : Locale(identifier: localeIdentifier)
    }

    public var displayTimeZone: TimeZone {
        followsSystemFormat || timeZoneIdentifier == "system" ? .autoupdatingCurrent : (TimeZone(identifier: timeZoneIdentifier) ?? .autoupdatingCurrent)
    }

    public var effectiveFormat: String {
        if followsSystemFormat { return SystemClockSettings.current().dateFormat }
        if useCustomFormat && !customFormat.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return customFormat
        }
        let template: String
        switch dateStyle {
        case .none: template = ""
        case .monthDay: template = "MMMd"
        case .weekday: template = "EEEMMMd"
        case .full: template = "yMMMMEEEEd"
        }
        let date = template.isEmpty ? "" : (DateFormatter.dateFormat(fromTemplate: template, options: 0, locale: displayLocale) ?? "MMM d")
        let time = (use24Hour ? "HH:mm" : "h:mm") + (showSeconds ? ":ss" : "") + (use24Hour ? "" : " a")
        return date.isEmpty ? time : date + "  " + time
    }

    public var refreshInterval: TimeInterval {
        ClockFormatter.containsSeconds(in: effectiveFormat) ? 1 : 60
    }

    public func display(_ id: String) -> DisplayPreferences {
        displays[id] ?? DisplayPreferences()
    }

    public func normalized() -> ClockPreferences {
        var value = self
        value.fontSize = fontSize.isFinite ? min(max(fontSize, 10), 48) : 13
        value.opacity = opacity.isFinite ? min(max(opacity, 0.2), 1) : 1
        value.horizontalInset = horizontalInset.isFinite ? min(max(horizontalInset, 0), 160) : 18
        value.verticalInset = verticalInset.isFinite ? min(max(verticalInset, 0), 160) : 8
        value.customFormat = String(customFormat.prefix(256))
        let fontName = installedFontName?.trimmingCharacters(in: .whitespacesAndNewlines)
        value.installedFontName = fontName.flatMap { $0.isEmpty ? nil : String($0.prefix(256)) }
        value.customTextColor = customTextColor?.normalized()
        value.shadow = shadow.normalized()
        var identifiers = Set<String>()
        value.excludedApplications = excludedApplications.compactMap { app in
            let id = app.bundleIdentifier.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !id.isEmpty, identifiers.insert(id).inserted else { return nil }
            let name = app.name.trimmingCharacters(in: .whitespacesAndNewlines)
            return ExcludedApplication(bundleIdentifier: id, name: name.isEmpty ? id : name)
        }
        for (id, var display) in value.displays {
            display.backgroundColor = display.backgroundColor?.normalized()
            if let horizontal = display.horizontalInset {
                display.horizontalInset = horizontal.isFinite ? min(max(horizontal, 0), 160) : value.horizontalInset
            }
            if let vertical = display.verticalInset {
                display.verticalInset = vertical.isFinite ? min(max(vertical, 0), 160) : value.verticalInset
            }
            value.displays[id] = display
        }
        for (displayID, applications) in applicationPositions {
            let fallback = value.defaultPosition(for: displayID)
            let normalized = applications.mapValues { application in
                ApplicationClockPosition(name: application.name, position: application.position.normalized(fallback: fallback))
            }
            value.applicationPositions[displayID] = normalized.isEmpty ? nil : normalized
        }
        return value
    }
}

import SwiftUI
import AppKit
import CornerTimeCore

enum SettingsPage: String, CaseIterable, Identifiable {
    case general, format, style, displays
    var id: String { rawValue }
    var title: String {
        switch self {
        case .general: return "常规"
        case .format: return "时间格式"
        case .style: return "外观样式"
        case .displays: return "显示器"
        }
    }
    var symbol: String {
        switch self {
        case .general: return "switch.2"
        case .format: return "calendar.badge.clock"
        case .style: return "textformat"
        case .displays: return "display.2"
        }
    }
    var detail: String {
        switch self {
        case .general: return "在全屏和专注工作时，也能随时看到时间。"
        case .format: return "让日期与时间，按你习惯的方式显示。"
        case .style: return "轻一点、小一点，或更清楚一点。"
        case .displays: return "为每一块屏幕，选择合适的显示方式。"
        }
    }
}

struct SettingsView: View {
    @ObservedObject var store: ClockStore
    @State private var page: SettingsPage = .general
    @State private var confirmReset = false
    @State private var previewDisplayID: String?
    @State private var positionApplicationIDs: [String: String] = [:]
    @State private var positionPickerError: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(store: ClockStore, initialPage: SettingsPage = .general) {
        self.store = store
        _page = State(initialValue: initialPage)
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(page.title).font(.system(size: 23, weight: .semibold))
                    Text(page.detail).font(.callout).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
                preview.padding(.horizontal, 24)
                Group {
                    switch page {
                    case .general: generalForm
                    case .format: formatForm
                    case .style: styleForm
                    case .displays: displaysForm
                    }
                }
                .formStyle(.grouped)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 720, minHeight: 650)
        .background(Color(nsColor: .windowBackgroundColor))
        .tint(.accentColor)
        .alert("恢复默认设置？", isPresented: $confirmReset) {
            Button("取消", role: .cancel) {}
            Button("恢复默认", role: .destructive) { store.reset() }
        } message: {
            Text("时钟的显示、格式、样式和显示器偏好将恢复默认。开机启动设置保持不变。")
        }
    }

    private var previewID: String {
        if let id = previewDisplayID, store.displays.contains(where: { $0.id == id }) { return id }
        return store.displays.first?.id ?? "preview"
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "clock").font(.system(size: 24, weight: .light)).foregroundStyle(.tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Corner Time").font(.system(size: 13, weight: .semibold))
                    Text("角落时钟").font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 26)
            .padding(.bottom, 24)
            VStack(spacing: 5) {
                ForEach(SettingsPage.allCases) { item in
                    Button {
                        page = item
                    } label: {
                        Label(item.title, systemImage: item.symbol)
                            .font(.system(size: 13, weight: page == item ? .medium : .regular))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(page == item ? Color.accentColor.opacity(0.13) : .clear, in: RoundedRectangle(cornerRadius: 7))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(page == item ? Color.accentColor : Color.primary)
                    .accessibilityAddTraits(page == item ? .isSelected : [])
                    .accessibilityIdentifier("settings.\(item.rawValue)")
                }
            }
            .padding(.horizontal, 10)
            Spacer()
            Divider().padding(.horizontal, 16)
            VStack(alignment: .leading, spacing: 6) {
                Text("一个安静的时间角落").font(.system(size: 11)).foregroundStyle(.secondary)
                Text("版本 1.0.0").font(.system(size: 10)).foregroundStyle(.tertiary)
            }
            .padding(16)
        }
        .frame(width: 170)
        .background(.regularMaterial)
    }

    private var preview: some View {
        let applicationID = page == .displays ? positionApplicationIDs[previewID] : nil
        let position = store.preferences.position(for: previewID, applicationID: applicationID)
        let horizontalPadding = store.preferences.followsSystemFormat ? 12 : 8 + position.horizontalInset / 5
        let verticalPadding = store.preferences.followsSystemFormat ? 12 : 8 + position.verticalInset / 5
        return VStack(spacing: 8) {
            HStack {
                Text("实时预览").font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
                if store.displays.count > 1 {
                    Picker("预览显示器", selection: Binding(get: { previewID }, set: { previewDisplayID = $0 })) {
                        ForEach(store.displays) { Text($0.name).tag($0.id) }
                    }
                    .labelsHidden()
                    .frame(maxWidth: 160)
                }
                Spacer()
                Circle().fill(store.preferences.isEnabled ? Color.green : Color.secondary).frame(width: 5, height: 5)
                Text(store.preferences.isEnabled ? "时钟已开启" : "时钟已暂停")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            RoundedRectangle(cornerRadius: 10)
                .fill(LinearGradient(colors: [Color(red: 0.17, green: 0.23, blue: 0.26), Color(red: 0.10, green: 0.14, blue: 0.17)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(alignment: previewAlignment(for: position.corner)) {
                    ClockFace(store: store, displayID: previewID)
                        .padding(position.corner.isRight ? .trailing : .leading, horizontalPadding)
                        .padding(position.corner.isTop ? .top : .bottom, verticalPadding)
                }
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .frame(height: 105)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: position.corner)
        }
    }

    private func previewAlignment(for corner: ClockCorner) -> Alignment {
        switch corner {
        case .topLeft: return .topLeading
        case .topRight: return .topTrailing
        case .bottomLeft: return .bottomLeading
        case .bottomRight: return .bottomTrailing
        }
    }

    private var generalForm: some View {
        Form {
            Section {
                Toggle("显示角落时钟", isOn: $store.preferences.isEnabled)
                Text("仅在全屏应用所在的屏幕显示时钟，普通桌面隐藏；每块屏幕独立判断。")
                    .font(.caption).foregroundStyle(.secondary)
                Toggle("置于应用之上", isOn: Binding(get: { store.preferences.effectiveAboveApps }, set: { store.preferences.aboveApps = $0 }))
                    .disabled(store.preferences.followsSystemFormat)
            } footer: {
                Text(store.preferences.followsSystemFormat ? "全屏时菜单栏隐藏后置于应用之上；菜单栏可见时自动隐藏。" : "开启置顶后，时钟可在全屏应用中显示，且不会拦截鼠标点击。")
            }
            Section("自动避让") {
                Toggle("菜单栏出现时隐藏", isOn: Binding(get: { store.preferences.effectiveHideForMenuBar }, set: { store.preferences.hideForMenuBar = $0 }))
                    .disabled(store.preferences.followsSystemFormat)
                Toggle("鼠标经过时隐藏", isOn: $store.preferences.hideOnHover)
                Text(store.preferences.followsSystemFormat ? "跟随系统模式固定在右上角，与系统时钟处于同一区域。全屏时显示，唤出菜单栏时避让。" : "菜单栏避让适用于左上角和右上角。刘海屏按顶部安全区定位；时钟与菜单栏重叠时会隐藏。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("全屏应用排除") {
                ApplicationExclusionsView(applications: $store.preferences.excludedApplications)
            }
            Section {
                Toggle("登录 Mac 时启动", isOn: Binding(get: { store.loginEnabled }, set: { store.setLoginEnabled($0) }))
                if let error = store.loginError {
                    Text(error).font(.caption).foregroundStyle(.orange).textSelection(.enabled)
                    Button("打开系统登录项设置") { SMLoginSettings.open() }
                }
            } footer: {
                Text("关闭设置窗口后，时钟继续运行。通过菜单栏中的时钟图标重新打开设置。")
            }
            if let error = store.storageError {
                Section { Text(error).foregroundStyle(.red) }
            }
            Section {
                Button("恢复默认设置…") { confirmReset = true }
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var formatForm: some View {
        Form {
            Section {
                Picker("时间格式", selection: $store.preferences.formatMode) {
                    ForEach(ClockFormatMode.allCases) { Text($0.title).tag($0) }
                }
                if store.preferences.followsSystemFormat {
                    Text("使用系统菜单栏时钟的日期、12 / 24 小时制与秒数设置。位置固定，间距由系统时钟区域自动确定。")
                        .font(.caption).foregroundStyle(.secondary)
                } else if store.preferences.useCustomFormat {
                    TextField("日期格式", text: $store.preferences.customFormat)
                        .font(.system(.body, design: .monospaced))
                        .accessibilityIdentifier("format.custom")
                    if store.preferences.customFormat.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text("格式为空，当前使用下方预设格式。")
                            .font(.caption).foregroundStyle(.orange)
                    }
                    Text("例如 EEE MMM d HH:mm:ss。HH 为 24 小时制，hh 为 12 小时制，a 为上午 / 下午；固定文字用单引号包围。")
                        .font(.caption).foregroundStyle(.secondary)
                    HStack {
                        Button("简洁时间") { store.preferences.customFormat = "HH:mm" }
                        Button("日期与星期") { store.preferences.customFormat = "MMM d EEE HH:mm" }
                        Button("精确到秒") { store.preferences.customFormat = "HH:mm:ss" }
                    }.controlSize(.small)
                } else {
                    Toggle("使用 24 小时制", isOn: $store.preferences.use24Hour)
                    Toggle("显示秒数", isOn: $store.preferences.showSeconds)
                    Picker("日期", selection: $store.preferences.dateStyle) {
                        ForEach(ClockDateStyle.allCases) { Text($0.title).tag($0) }
                    }
                }
            }
            Section("语言与时区") {
                if store.preferences.followsSystemFormat {
                    LabeledContent("时间语言", value: "跟随系统")
                    LabeledContent("时区", value: "跟随系统")
                } else {
                    Picker("时间语言", selection: $store.preferences.localeIdentifier) {
                        Text("跟随系统").tag("system")
                        Text("简体中文").tag("zh_CN")
                        Text("繁體中文").tag("zh_TW")
                        Text("English").tag("en_US")
                        Text("Nederlands").tag("nl_NL")
                        Text("Français").tag("fr_FR")
                        Text("Deutsch").tag("de_DE")
                        Text("日本語").tag("ja_JP")
                        Text("한국어").tag("ko_KR")
                        Text("Русский").tag("ru_RU")
                        Text("Español").tag("es_ES")
                    }
                    Picker("时区", selection: $store.preferences.timeZoneIdentifier) {
                        Text("跟随系统").tag("system")
                        ForEach(timeZones, id: \.self) { zone in
                            Text(TimeZone(identifier: zone)?.localizedName(for: .standard, locale: Locale(identifier: "zh_CN")) ?? zone).tag(zone)
                        }
                    }
                }
            }
            Section {
                Text(store.preferences.followsSystemFormat ? "修改系统菜单栏时钟设置后会自动同步。菜单栏正常显示时，此时钟隐藏以避免重复。" : "时间随系统时钟更新；不显示秒数时，按分钟边界刷新。自定义格式遵循 Unicode 日期格式规则。")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var timeZones: [String] {
        var zones = ["Asia/Shanghai", "Asia/Hong_Kong", "Asia/Taipei", "Asia/Tokyo", "Asia/Seoul", "Asia/Singapore", "Asia/Kolkata", "Asia/Dubai", "Europe/London", "Europe/Paris", "Europe/Berlin", "Europe/Moscow", "America/New_York", "America/Chicago", "America/Denver", "America/Los_Angeles", "Australia/Sydney", "Pacific/Auckland", "Etc/UTC"]
        let selected = store.preferences.timeZoneIdentifier
        if selected != "system" && !zones.contains(selected) { zones.append(selected) }
        return zones
    }

    private var styleForm: some View {
        Form {
            Section("字体") {
                if store.preferences.followsSystemFormat {
                    Picker("字体家族", selection: $store.preferences.font) {
                        ForEach(ClockFont.allCases) { Text($0.title).tag($0) }
                    }
                    Text("已安装字体可在预设格式或自定义格式下选择。")
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    InstalledFontPicker(preferences: $store.preferences)
                }
                if store.preferences.followsSystemFormat || store.preferences.installedFontName == nil {
                    Picker("字重", selection: $store.preferences.weight) {
                        ForEach(ClockWeight.allCases) { Text($0.title).tag($0) }
                    }
                }
                valueSlider("字号", value: $store.preferences.fontSize, range: 10...48, suffix: "pt")
            }
            Section("颜色与可读性") {
                ColorPicker("文字颜色", selection: Binding(get: { store.preferences.textColor }, set: {
                    if let color = ClockColor(color: $0) { store.preferences.customTextColor = color }
                }), supportsOpacity: false)
                HStack {
                    Text("常用颜色").foregroundStyle(.secondary)
                    Spacer()
                    ForEach(ClockTint.allCases) { tint in
                        Button {
                            store.preferences.tint = tint
                            store.preferences.customTextColor = nil
                        } label: {
                            Circle().fill(tint.color.swiftUIColor)
                                .frame(width: 18, height: 18)
                                .overlay(Circle().strokeBorder(.gray.opacity(0.5), lineWidth: 1))
                                .padding(3)
                        }
                        .buttonStyle(.plain)
                        .help(tint.title)
                        .accessibilityLabel(tint.title)
                    }
                }
                HStack {
                    Text("不透明度")
                    Slider(value: $store.preferences.opacity, in: 0.2...1, step: 0.05).accessibilityLabel("不透明度")
                    Text("\(Int((store.preferences.opacity * 100).rounded()))%")
                        .monospacedDigit().foregroundStyle(.secondary).frame(width: 48, alignment: .trailing)
                }
                Text("背景的颜色和透明度可在「显示器」中分别设置。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("文字阴影") {
                Toggle("启用阴影", isOn: $store.preferences.shadow.enabled)
                if store.preferences.shadow.enabled {
                    ColorPicker("阴影颜色", selection: Binding(get: { store.preferences.shadow.color.swiftUIColor }, set: {
                        if let color = ClockColor(color: $0) { store.preferences.shadow.color = color }
                    }), supportsOpacity: false)
                    HStack {
                        Text("阴影强度")
                        Slider(value: $store.preferences.shadow.opacity, in: 0...1, step: 0.05).accessibilityLabel("阴影强度")
                        Text("\(Int((store.preferences.shadow.opacity * 100).rounded()))%")
                            .monospacedDigit().foregroundStyle(.secondary).frame(width: 52, alignment: .trailing)
                    }
                    valueSlider("模糊半径", value: $store.preferences.shadow.radius, range: 0...20, suffix: "pt", step: 0.5)
                    valueSlider("水平偏移", value: $store.preferences.shadow.horizontalOffset, range: -20...20, suffix: "pt")
                    valueSlider("垂直偏移", value: $store.preferences.shadow.verticalOffset, range: -20...20, suffix: "pt")
                    Text("正值向右、向下移动。阴影仅作用于文字，可与时钟背景同时使用。")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Section("位置") {
                Picker("默认屏幕角落", selection: Binding(get: { store.preferences.effectiveCorner }, set: { store.preferences.corner = $0 })) {
                    ForEach(ClockCorner.allCases) { Text($0.title).tag($0) }
                }
                .disabled(store.preferences.followsSystemFormat)
                Text(store.preferences.followsSystemFormat ? "跟随系统模式锁定右上角位置与间距。" : "在「显示器」中调整每块屏幕的默认间距，或为全屏应用单独设置位置。")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func valueSlider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, suffix: String, step: Double = 1) -> some View {
        HStack {
            Text(title).frame(width: 58, alignment: .leading)
            Slider(value: value, in: range, step: step).accessibilityLabel(title)
            Text("\(value.wrappedValue.formatted(.number.precision(.fractionLength(0...1)))) \(suffix)")
                .monospacedDigit().foregroundStyle(.secondary).frame(width: 52, alignment: .trailing)
        }
    }

    private var displaysForm: some View {
        Form {
            ForEach(store.displays) { display in
                Section {
                    HStack(spacing: 10) {
                        Image(systemName: display.isMain ? "laptopcomputer" : "display")
                            .font(.system(size: 24, weight: .light)).foregroundStyle(.secondary)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(display.name).fontWeight(.medium)
                            Text("\(Int(display.screen.frame.width)) × \(Int(display.screen.frame.height)) pt\(display.isMain ? " · 主显示器" : "")")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }.padding(.vertical, 4)
                    Toggle("在此显示器显示", isOn: Binding(get: { store.preferences.display(display.id).enabled }, set: { store.setDisplay(display.id, enabled: $0) }))
                    Toggle("显示时钟背景", isOn: Binding(get: { store.preferences.display(display.id).background }, set: {
                        previewDisplayID = display.id
                        store.setDisplay(display.id, background: $0)
                    }))
                    if store.preferences.display(display.id).background {
                        ColorPicker("背景颜色", selection: Binding(get: { store.preferences.backgroundRGBA(for: display.id).swiftUIColor }, set: {
                            if let color = ClockColor(color: $0) {
                                previewDisplayID = display.id
                                store.setDisplay(display.id, backgroundColor: color)
                            }
                        }), supportsOpacity: true)
                        if store.preferences.display(display.id).backgroundColor != nil {
                            Button("恢复默认背景颜色") {
                                previewDisplayID = display.id
                                store.preferences.displays[display.id]?.backgroundColor = nil
                            }
                            .font(.caption)
                        }
                    }
                    if store.preferences.followsSystemFormat {
                        LabeledContent("时钟位置", value: "右上角 · 对齐系统时钟")
                        Text("切回预设或自定义格式后恢复此屏幕保存的应用位置和间距。")
                            .font(.caption).foregroundStyle(.secondary)
                    } else {
                        positionControls(for: display.id)
                    }
                }
            }
            Section {
                Label("自动识别连接或断开的显示器，并记住每块屏幕的偏好。", systemImage: "cable.connector")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .alert("无法添加应用", isPresented: Binding(get: { positionPickerError != nil }, set: { if !$0 { positionPickerError = nil } })) {
            Button("好", role: .cancel) {}
        } message: {
            Text(positionPickerError ?? "")
        }
    }

    @ViewBuilder private func positionControls(for displayID: String) -> some View {
        let positions = store.preferences.applicationPositions[displayID] ?? [:]
        let selectedID = positionApplicationIDs[displayID].flatMap { positions[$0] == nil ? nil : $0 }
        let applicationIDs = positions.keys.sorted {
            let order = (positions[$0]?.name ?? $0).localizedStandardCompare(positions[$1]?.name ?? $1)
            return order == .orderedSame ? $0 < $1 : order == .orderedAscending
        }
        Picker("位置适用范围", selection: Binding(get: { selectedID }, set: {
            previewDisplayID = displayID
            positionApplicationIDs[displayID] = $0
        })) {
            Text("默认位置").tag(String?.none)
            ForEach(applicationIDs, id: \.self) { id in
                Text(positions[id]?.name ?? id).tag(Optional(id))
            }
        }
        if let selectedID {
            Picker("屏幕角落", selection: applicationPosition(displayID, selectedID, \.corner)) {
                ForEach(ClockCorner.allCases) { Text($0.title).tag($0) }
            }
            valueSlider("水平间距", value: applicationPosition(displayID, selectedID, \.horizontalInset), range: 0...160, suffix: "pt")
            valueSlider("垂直间距", value: applicationPosition(displayID, selectedID, \.verticalInset), range: 0...160, suffix: "pt")
        } else {
            LabeledContent("默认屏幕角落", value: store.preferences.corner.title)
            valueSlider("水平间距", value: Binding(get: { store.preferences.horizontalInset(for: displayID) }, set: {
                previewDisplayID = displayID
                store.setDisplay(displayID, horizontalInset: $0)
            }), range: 0...160, suffix: "pt")
            valueSlider("垂直间距", value: Binding(get: { store.preferences.verticalInset(for: displayID) }, set: {
                previewDisplayID = displayID
                store.setDisplay(displayID, verticalInset: $0)
            }), range: 0...160, suffix: "pt")
        }
        HStack {
            Button("添加应用位置…") { addApplicationPosition(for: displayID) }
            if let selectedID {
                Spacer()
                Button("恢复此应用的默认位置") {
                    store.preferences.applicationPositions[displayID]?[selectedID] = nil
                    positionApplicationIDs[displayID] = nil
                    previewDisplayID = displayID
                }
            }
        }
    }

    private func applicationPosition<Value>(_ displayID: String, _ appID: String, _ field: WritableKeyPath<ClockPosition, Value>) -> Binding<Value> {
        Binding(get: { store.preferences.position(for: displayID, applicationID: appID)[keyPath: field] }, set: { value in
            previewDisplayID = displayID
            store.preferences.applicationPositions[displayID]?[appID]?.position[keyPath: field] = value
        })
    }

    private func addApplicationPosition(for displayID: String) {
        guard let url = ApplicationPicker.choose(title: "选择要设置时钟位置的应用").first else { return }
        guard !store.preferences.followsSystemFormat else { return }
        guard let app = PickedApplication(url: url) else {
            positionPickerError = "无法读取 \(url.lastPathComponent) 的应用标识。"
            return
        }
        if store.preferences.applicationPositions[displayID]?[app.bundleIdentifier] == nil {
            let position = store.preferences.position(for: displayID)
            store.preferences.applicationPositions[displayID, default: [:]][app.bundleIdentifier] = ApplicationClockPosition(name: app.name, position: position)
        }
        positionApplicationIDs[displayID] = app.bundleIdentifier
        previewDisplayID = displayID
    }
}

private enum SMLoginSettings {
    static func open() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }
}

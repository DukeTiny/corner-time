import AppKit
import SwiftUI
import CornerTimeCore

struct InstalledFontFace: Identifiable {
    let id: String
    let title: String
}

enum InstalledFonts {
    static var families: [String] {
        NSFontManager.shared.availableFontFamilies
            .filter { !$0.hasPrefix(".") }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    static func faces(in family: String) -> [InstalledFontFace] {
        (NSFontManager.shared.availableMembers(ofFontFamily: family) ?? []).compactMap { member in
            guard member.count >= 2, let name = member[0] as? String, let style = member[1] as? String else { return nil }
            return InstalledFontFace(id: name, title: style)
        }
    }

    static func defaultFace(in family: String) -> String? {
        NSFontManager.shared.font(withFamily: family, traits: [], weight: 5, size: 13)?.fontName
            ?? faces(in: family).first?.id
    }
}

struct InstalledFontPicker: View {
    @Binding var preferences: ClockPreferences
    @State private var showingFonts = false
    @State private var search = ""
    @State private var families: [String] = []

    private var selectedFont: NSFont? {
        preferences.installedFontName.flatMap { NSFont(name: $0, size: preferences.fontSize) }
    }

    private var filteredFamilies: [String] {
        families.filter { search.isEmpty || $0.localizedStandardContains(search) }
    }

    var body: some View {
        HStack {
            Text("字体家族")
            Spacer()
            Button {
                families = InstalledFonts.families
                search = ""
                showingFonts = true
            } label: {
                HStack {
                    Text(selectedFont?.familyName ?? preferences.installedFontName ?? preferences.font.title)
                        .lineLimit(1).truncationMode(.middle)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.caption2)
                }
                .frame(width: 210)
            }
            .accessibilityLabel("选择字体")
            .popover(isPresented: $showingFonts, arrowEdge: .bottom) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("选择字体").font(.headline)
                    TextField("搜索已安装字体", text: $search)
                        .textFieldStyle(.roundedBorder)
                    List {
                        Section("系统字体") {
                            ForEach(ClockFont.allCases.filter { search.isEmpty || $0.title.localizedStandardContains(search) }) { font in
                                Button {
                                    preferences.font = font
                                    preferences.installedFontName = nil
                                    showingFonts = false
                                } label: {
                                    fontRow(font.title, selected: preferences.installedFontName == nil && preferences.font == font)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        Section("已安装字体 · \(filteredFamilies.count)") {
                            ForEach(filteredFamilies, id: \.self) { family in
                                Button {
                                    if let name = InstalledFonts.defaultFace(in: family) {
                                        preferences.installedFontName = name
                                        showingFonts = false
                                    }
                                } label: {
                                    fontRow(family, selected: selectedFont?.familyName == family)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .listStyle(.inset)
                    if filteredFamilies.isEmpty {
                        Text("没有找到匹配的已安装字体。").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding(16)
                .frame(width: 340, height: 420)
            }
        }
        if let family = selectedFont?.familyName {
            Picker("字形", selection: $preferences.installedFontName) {
                ForEach(InstalledFonts.faces(in: family)) { face in
                    Text(face.title).tag(Optional(face.id))
                }
            }
        } else if preferences.installedFontName != nil {
            Text("所选字体当前不可用，已使用 \(preferences.font.title) 显示。可重新选择已安装字体。")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func fontRow(_ title: String, selected: Bool) -> some View {
        HStack {
            Text(title).lineLimit(1)
            Spacer()
            if selected { Image(systemName: "checkmark").foregroundStyle(Color.accentColor) }
        }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
    }
}

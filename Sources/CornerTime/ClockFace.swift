import AppKit
import SwiftUI
import CornerTimeCore

extension ClockPreferences {
    var nsFont: NSFont {
        if !followsSystemFormat, let name = installedFontName, let installed = NSFont(name: name, size: fontSize) {
            return installed
        }
        let nsWeight: NSFont.Weight
        switch weight {
        case .regular: nsWeight = .regular
        case .medium: nsWeight = .medium
        case .semibold: nsWeight = .semibold
        case .bold: nsWeight = .bold
        }
        let base = NSFont.systemFont(ofSize: fontSize, weight: nsWeight)
        switch font {
        case .standard: return base
        case .monospaced: return .monospacedSystemFont(ofSize: fontSize, weight: nsWeight)
        case .rounded:
            guard let descriptor = base.fontDescriptor.withDesign(.rounded) else { return base }
            return NSFont(descriptor: descriptor, size: fontSize) ?? base
        }
    }

    var textColor: Color { textRGBA.swiftUIColor }
}

extension ClockColor {
    var swiftUIColor: Color {
        let value = normalized()
        return Color(.sRGB, red: value.red, green: value.green, blue: value.blue, opacity: value.alpha)
    }

    init?(color: Color) {
        guard let value = NSColor(color).usingColorSpace(.sRGB) else { return nil }
        self.init(red: Double(value.redComponent), green: Double(value.greenComponent), blue: Double(value.blueComponent), alpha: Double(value.alphaComponent))
    }
}

final class ClockPanelLayout: ObservableObject {
    @Published private(set) var shadowInsets = EdgeInsets()

    func updateShadowInsets(_ insets: EdgeInsets) {
        if shadowInsets != insets { shadowInsets = insets }
    }
}

struct ClockPanelFace: View {
    let store: ClockStore
    let displayID: String
    @ObservedObject var layout: ClockPanelLayout

    var body: some View {
        ClockFace(store: store, displayID: displayID, shadowInsets: layout.shadowInsets)
    }
}

struct ClockFace: View {
    @ObservedObject var store: ClockStore
    let displayID: String
    var shadowInsets: EdgeInsets?
    private var background: Bool { store.preferences.display(displayID).background }
    private var shadow: ClockShadow { store.preferences.shadow.normalized() }

    var body: some View {
        Text(store.timeText)
            .font(Font(store.preferences.nsFont))
            .foregroundStyle(store.preferences.textColor)
            .lineLimit(1)
            .truncationMode(.tail)
            .shadow(color: shadow.enabled ? shadow.color.swiftUIColor.opacity(shadow.opacity) : .clear, radius: shadow.radius, x: shadow.horizontalOffset, y: shadow.verticalOffset)
            .padding(.horizontal, background ? 9 : 4)
            .padding(.vertical, background ? 5 : 2)
            .background {
                if background {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(store.preferences.backgroundRGBA(for: displayID).swiftUIColor)
                }
            }
            .padding(shadowInsets ?? EdgeInsets(top: shadow.padding, leading: shadow.padding, bottom: shadow.padding, trailing: shadow.padding))
            .opacity(store.preferences.opacity)
            .accessibilityLabel("角落时钟，\(store.timeText)")
    }
}

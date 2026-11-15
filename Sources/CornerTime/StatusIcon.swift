import AppKit

enum StatusIcon {
    static let image: NSImage = {
        let source = Bundle.main.url(forResource: "StatusIcon", withExtension: "png")
            ?? URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources/StatusIcon.png")
        guard let image = NSImage(contentsOf: source) else {
            preconditionFailure("Cannot load Corner Time status icon: \(source.path)")
        }
        image.size = NSSize(width: 18, height: 18)
        image.isTemplate = true
        image.accessibilityDescription = "Corner Time · 转角时钟与 time"
        image.setName(NSImage.Name("CornerTimeStatusIcon"))
        return image
    }()
}

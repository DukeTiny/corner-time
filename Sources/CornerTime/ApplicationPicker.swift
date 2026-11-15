import AppKit
import UniformTypeIdentifiers

struct PickedApplication {
    let bundleIdentifier: String
    let name: String

    init?(url: URL) {
        guard let bundle = Bundle(url: url), let identifier = bundle.bundleIdentifier, !identifier.isEmpty else { return nil }
        bundleIdentifier = identifier
        name = (bundle.localizedInfoDictionary?["CFBundleDisplayName"] as? String)
            ?? (bundle.infoDictionary?["CFBundleDisplayName"] as? String)
            ?? (bundle.infoDictionary?["CFBundleName"] as? String)
            ?? url.deletingPathExtension().lastPathComponent
    }
}

enum ApplicationPicker {
    static func choose(title: String, allowsMultipleSelection: Bool = false) -> [URL] {
        let panel = NSOpenPanel()
        panel.title = title
        panel.prompt = "添加"
        panel.allowedContentTypes = [.applicationBundle]
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = allowsMultipleSelection
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        return panel.runModal() == .OK ? panel.urls : []
    }
}

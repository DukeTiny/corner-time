import AppKit
import SwiftUI
import CornerTimeCore

struct ApplicationExclusionsView: View {
    @Binding var applications: [ExcludedApplication]
    @State private var error: String?

    var body: some View {
        if applications.isEmpty {
            Text("尚未排除任何应用").foregroundStyle(.secondary)
        }
        ForEach(applications) { app in
            HStack(spacing: 10) {
                if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleIdentifier) {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                        .resizable().frame(width: 28, height: 28)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(app.name)
                    Text(app.bundleIdentifier).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                }
                Spacer()
                Button {
                    applications.removeAll { $0.bundleIdentifier == app.bundleIdentifier }
                } label: {
                    Image(systemName: "minus.circle")
                }
                .buttonStyle(.borderless)
                .help("移除 \(app.name)")
                .accessibilityLabel("移除 \(app.name)")
            }
        }
        Button("添加应用…", action: chooseApplications)
        if let error { Text(error).font(.caption).foregroundStyle(.orange) }
        Text("这些应用进入全屏后不显示时钟。分屏全屏中，任一应用在名单内即隐藏该屏时钟。")
            .font(.caption).foregroundStyle(.secondary)
    }

    private func chooseApplications() {
        let urls = ApplicationPicker.choose(title: "选择全屏时隐藏时钟的应用", allowsMultipleSelection: true)
        guard !urls.isEmpty else { return }
        error = nil
        for url in urls {
            guard let app = PickedApplication(url: url) else {
                error = "无法读取 \(url.lastPathComponent) 的应用标识。"
                continue
            }
            guard !applications.contains(where: { $0.bundleIdentifier == app.bundleIdentifier }) else { continue }
            applications.append(ExcludedApplication(bundleIdentifier: app.bundleIdentifier, name: app.name))
        }
    }
}

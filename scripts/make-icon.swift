import AppKit
import ImageIO

let arguments = CommandLine.arguments
let fileManager = FileManager.default
guard arguments.count >= 2 else {
    fatalError("Usage: swift scripts/make-icon.swift output-directory [resources-directory]")
}
let resources = arguments.count > 2
    ? URL(fileURLWithPath: arguments[2], isDirectory: true)
    : URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources")
let output = URL(fileURLWithPath: arguments[1], isDirectory: true).appendingPathComponent("AppIcon.iconset")
try fileManager.createDirectory(at: output, withIntermediateDirectories: true)
let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
for points in [16, 32, 128, 256, 512] {
    let sourceURL = resources.appendingPathComponent(points == 16 ? "AppIcon-small.png" : "AppIcon.png")
    guard let source = CGImageSourceCreateWithURL(sourceURL as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
          image.width == 1024, image.height == 1024 else {
        fatalError("Expected 1024 × 1024 icon: \(sourceURL.path)")
    }
    for scale in [1, 2] {
        let pixels = points * scale
        let suffix = scale == 2 ? "@2x" : ""
        let destinationURL = output.appendingPathComponent("icon_\(points)x\(points)\(suffix).png")
        if pixels == 1024 {
            try Data(contentsOf: sourceURL).write(to: destinationURL)
            continue
        }
        guard let context = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: colorSpace,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            fatalError("Cannot create icon bitmap: \(pixels)")
        }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: pixels, height: pixels))
        guard let scaled = context.makeImage(),
              let destination = CGImageDestinationCreateWithURL(destinationURL as CFURL, "public.png" as CFString, 1, nil) else {
            fatalError("Cannot create PNG: \(destinationURL.path)")
        }
        CGImageDestinationAddImage(destination, scaled, nil)
        guard CGImageDestinationFinalize(destination) else {
            fatalError("Cannot write PNG: \(destinationURL.path)")
        }
    }
}

#!/usr/bin/env swift
// Run "swift Scripts/DrawIcon.swift" from the project root to regenerate the app icon.
// Requires Xcode 26 with Icon Composer.

import AppKit

private let space = CGColorSpace(name: CGColorSpace.sRGB)!

private func color(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: space, components: [
        CGFloat(hex >> 16) / 255, CGFloat(hex >> 8 & 255) / 255, CGFloat(hex & 255) / 255, alpha
    ])!
}

private func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

private func monogram() -> CGPath {
    let path = CGMutablePath()
    path.move(to: point(367, 253))
    path.addCurve(to: point(301, 319), control1: point(330, 253), control2: point(301, 282))
    path.addLine(to: point(301, 705))
    path.addCurve(to: point(367, 771), control1: point(301, 742), control2: point(330, 771))
    path.addCurve(to: point(433, 705), control1: point(404, 771), control2: point(433, 742))
    path.addLine(to: point(433, 631))
    path.addQuadCurve(to: point(447, 597), control: point(433, 611))
    path.addLine(to: point(472, 572))
    path.addQuadCurve(to: point(494, 573), control: point(484, 560))
    path.addLine(to: point(620, 744))
    path.addCurve(to: point(712, 758), control1: point(642, 773), control2: point(683, 780))
    path.addCurve(to: point(726, 666), control1: point(741, 736), control2: point(748, 695))
    path.addLine(to: point(590, 484))
    path.addQuadCurve(to: point(592, 458), control: point(580, 470))
    path.addLine(to: point(685, 365))
    path.addCurve(to: point(685, 272), control1: point(711, 339), control2: point(711, 298))
    path.addCurve(to: point(592, 272), control1: point(659, 246), control2: point(618, 246))
    path.addLine(to: point(450, 417))
    path.addQuadCurve(to: point(433, 410), control: point(433, 434))
    path.addLine(to: point(433, 319))
    path.addCurve(to: point(367, 253), control1: point(433, 282), control2: point(404, 253))
    path.closeSubpath()
    return path
}

private func background(_ cg: CGContext) {
    let colors = [color(0x43B8FF), color(0x1678FE), color(0x0D4BE4), color(0x1632BE)]
    let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!
    cg.drawLinearGradient(gradient, start: point(398, 68), end: point(636, 941),
                          options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])

    func glow(_ ink: CGColor, at center: CGPoint, radius: CGFloat) {
        let stops = CGGradient(colorsSpace: space, colors: [ink, ink.copy(alpha: 0)!] as CFArray, locations: nil)!
        cg.drawRadialGradient(stops, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
    }
    glow(color(0x87F4FF, 0.95), at: point(220, 71), radius: 610)
    glow(color(0x00D4FF, 0.73), at: point(923, 576), radius: 489)
    glow(color(0x613BFF, 0.48), at: point(82, 864), radius: 493)
    glow(color(0x5FB8FF, 0.29), at: point(559, 1014), radius: 300)
}

private func png(size: Int = 1024, draw: (CGContext) -> Void) -> Data {
    let cg = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
                       space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    cg.translateBy(x: 0, y: CGFloat(size))
    cg.scaleBy(x: CGFloat(size) / 1024, y: -CGFloat(size) / 1024)
    draw(cg)
    let bitmap = NSBitmapImageRep(cgImage: cg.makeImage()!)
    return bitmap.representation(using: .png, properties: [:])!
}

@discardableResult
private func run(_ tool: String, _ arguments: [String]) throws -> String {
    let process = Process()
    let output = Pipe()
    process.executableURL = URL(fileURLWithPath: tool)
    process.arguments = arguments
    process.standardOutput = output
    try process.run()
    let data = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    guard process.terminationStatus == 0 else { throw CocoaError(.fileWriteUnknown) }
    return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
}

private func buildIcon() throws {
    let files = FileManager.default
    let document = URL(fileURLWithPath: "Resources/KeyStill.icon")
    let assets = document.appendingPathComponent("Assets")
    try files.createDirectory(at: assets, withIntermediateDirectories: true)
    try png(draw: background).write(to: assets.appendingPathComponent("Blue.png"))
    try png { cg in
        cg.addPath(monogram())
        cg.setFillColor(color(0xFFFFFF))
        cg.fillPath()
    }.write(to: assets.appendingPathComponent("K.png"))

    // Flatten the same Liquid Glass artwork for older systems, the disk image and the README.
    let scratch = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let set = scratch.appendingPathComponent("KeyStill.iconset")
    try files.createDirectory(at: set, withIntermediateDirectories: true)
    defer { try? files.removeItem(at: scratch) }
    let preview = scratch.appendingPathComponent("Preview.png")
    let developer = try run("/usr/bin/xcode-select", ["--print-path"])
    let composer = URL(fileURLWithPath: developer).deletingLastPathComponent()
        .appendingPathComponent("Applications/Icon Composer.app/Contents/Executables/ictool")
    try run(composer.path, [document.path, "--export-image", "--output-file", preview.path,
                            "--platform", "macOS", "--rendition", "Default",
                            "--width", "1024", "--height", "1024", "--scale", "1"])
    guard let glass = NSBitmapImageRep(data: try Data(contentsOf: preview))?.cgImage else { throw CocoaError(.fileReadCorruptFile) }

    for points in [16, 32, 128, 256, 512] {
        for multiplier in 1...2 {
            let size = points * multiplier
            let name = "icon_\(points)x\(points)" + (multiplier == 2 ? "@2x" : "") + ".png"
            let image = png(size: size) { cg in
                cg.translateBy(x: 0, y: 1024)
                cg.scaleBy(x: 1, y: -1)
                cg.interpolationQuality = .high
                let scale = CGFloat(size) / 1024
                cg.setShadow(offset: CGSize(width: 0, height: -14 * scale), blur: 24 * scale, color: color(0x00152E, 0.24))
                cg.draw(glass, in: CGRect(x: 100, y: 100, width: 824, height: 824))
            }
            try image.write(to: set.appendingPathComponent(name))
            if size == 1024 { try image.write(to: URL(fileURLWithPath: "Docs/Logo.png")) }
        }
    }
    try run("/usr/bin/iconutil", ["--convert", "icns", "--output", "Resources/KeyStill.icns", set.path])
}

try buildIcon()

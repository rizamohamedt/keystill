// Render the disk image at both Finder scales. Coordinates are in points.
import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let bounds = NSRect(x: 0, y: 0, width: 560, height: 310)

func ink(_ rgb: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat(rgb >> 8 & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: alpha)
}

func center(_ text: String, top: CGFloat, size: CGFloat, weight: NSFont.Weight, color: NSColor) {
    let label = NSAttributedString(string: text, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color,
    ])
    label.draw(at: NSPoint(x: bounds.midX - label.size().width / 2,
                           y: bounds.height - top - label.size().height))
}

func draw() {
    NSGradient(starting: ink(0xF3FAFF), ending: ink(0xC3DBFF))!.draw(in: bounds, angle: -80)
    for (x, y, color) in [(-50, 70, 0x88BFFF), (560, 220, 0x7FEDFA), (260, -95, 0xB5A2FA)] {
        let point = NSPoint(x: x, y: y)
        let gradient = NSGradient(starting: ink(color, 0.65), ending: ink(color, 0))!
        gradient.draw(fromCenter: point, radius: 0, toCenter: point, radius: 310, options: [])
    }

    for (x, y, radius) in [(-160, 315, 249), (480, -200, 335), (530, -125, 210)] {
        let arc = NSBezierPath(ovalIn: NSRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius))
        NSGradient(starting: ink(0xFFFFFF, 0), ending: ink(0xFFFFFF, 0.35))!.draw(in: arc, angle: 65)
        ink(0xFFFFFF, 0.55).setStroke()
        arc.stroke()
    }

    center("Install KeyStill", top: 32, size: 27, weight: .bold, color: ink(0x0A2647))
    center("Drag KeyStill to Applications, then open it from there.",
           top: 72, size: 14, weight: .regular, color: ink(0x234466))

    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 244, y: 135))
    arrow.line(to: NSPoint(x: 316, y: 135))
    arrow.move(to: NSPoint(x: 301, y: 150))
    arrow.line(to: NSPoint(x: 316, y: 135))
    arrow.line(to: NSPoint(x: 301, y: 120))
    arrow.lineWidth = 5
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    ink(0x1860CA).setStroke()
    arrow.stroke()
}

for scale in [1, 2] {
    let image = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(bounds.width) * scale, pixelsHigh: Int(bounds.height) * scale,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
        bytesPerRow: 0, bitsPerPixel: 0
    )!
    image.size = bounds.size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    let name = scale == 1 ? "Background.png" : "Background@2x.png"
    try image.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(name))
}

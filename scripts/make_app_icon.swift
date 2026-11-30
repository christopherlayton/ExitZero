// Draws the Exit Zero app icon and writes every macOS size into the asset catalog.
//   swift scripts/make_app_icon.swift
// Placeholder (Step 1): a desert road running to a dusk horizon under a low sun. Step 15
// replaces the drawing with the planned van on a road under a `#!` sign; the size-writing part
// at the bottom stays as it is. (Ported from Sample Space's make_app_icon.swift.)
import AppKit

let root = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent().deletingLastPathComponent()
let set = root.appendingPathComponent("ExitZero/Assets.xcassets/AppIcon.appiconset")
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)

func color(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) -> NSColor {
    NSColor(srgbRed: r, green: g, blue: b, alpha: a)
}

func drawIcon(size: CGFloat) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    let s = size / 1024
    ctx.scaleBy(x: s, y: s)

    // macOS icon grid: an 824-point rounded square centred on the 1024 canvas.
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: color(0, 0, 0, 0.45).cgColor)
    ctx.addPath(shape); ctx.setFillColor(color(0.22, 0.18, 0.42).cgColor); ctx.fillPath()
    ctx.restoreGState()
    ctx.addPath(shape); ctx.clip()

    // Dusk sky (CoreGraphics y runs upwards: 924 is the top of the tile).
    let horizon: CGFloat = 430
    let sky = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                         colors: [color(0.22, 0.18, 0.42).cgColor, color(0.96, 0.52, 0.36).cgColor] as CFArray,
                         locations: [0, 1])!
    ctx.drawLinearGradient(sky, start: CGPoint(x: 0, y: 924), end: CGPoint(x: 0, y: horizon), options: [])

    // Low sun with a glow.
    let sun = CGPoint(x: 512, y: horizon + 70)
    let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                          colors: [color(1.0, 0.78, 0.32, 0.7).cgColor, color(1.0, 0.78, 0.32, 0).cgColor] as CFArray,
                          locations: [0, 1])!
    ctx.drawRadialGradient(glow, startCenter: sun, startRadius: 0, endCenter: sun, endRadius: 330, options: [])
    ctx.setFillColor(color(1.0, 0.82, 0.40).cgColor)
    ctx.fillEllipse(in: CGRect(x: sun.x - 120, y: sun.y - 120, width: 240, height: 240))

    // Mesas on the horizon.
    ctx.setFillColor(color(0.42, 0.20, 0.18).cgColor)
    let mesas: [(CGFloat, CGFloat, CGFloat)] = [(100, 260, 90), (300, 380, 40), (640, 820, 70), (820, 924, 30)]
    for (x0, x1, h) in mesas {
        ctx.move(to: CGPoint(x: x0, y: horizon)); ctx.addLine(to: CGPoint(x: x0 + 20, y: horizon + h))
        ctx.addLine(to: CGPoint(x: x1 - 20, y: horizon + h)); ctx.addLine(to: CGPoint(x: x1, y: horizon))
        ctx.closePath(); ctx.fillPath()
    }

    // Desert floor.
    ctx.setFillColor(color(0.86, 0.62, 0.40).cgColor)
    ctx.fill(CGRect(x: 100, y: 100, width: 824, height: horizon - 100))

    // The road, narrowing to the horizon, with a dashed centre line.
    ctx.setFillColor(color(0.17, 0.17, 0.19).cgColor)
    ctx.move(to: CGPoint(x: 240, y: 100)); ctx.addLine(to: CGPoint(x: 500, y: horizon))
    ctx.addLine(to: CGPoint(x: 524, y: horizon)); ctx.addLine(to: CGPoint(x: 784, y: 100))
    ctx.closePath(); ctx.fillPath()
    ctx.setFillColor(color(1.0, 0.82, 0.30).cgColor)
    var y: CGFloat = 100
    var dash: CGFloat = 80
    while y + dash < horizon - 10 {
        let t0 = (y - 100) / (horizon - 100), t1 = (y + dash - 100) / (horizon - 100)
        let w0 = 22 * (1 - t0) + 2, w1 = 22 * (1 - t1) + 2
        ctx.move(to: CGPoint(x: 512 - w0 / 2, y: y)); ctx.addLine(to: CGPoint(x: 512 - w1 / 2, y: y + dash))
        ctx.addLine(to: CGPoint(x: 512 + w1 / 2, y: y + dash)); ctx.addLine(to: CGPoint(x: 512 + w0 / 2, y: y))
        ctx.closePath(); ctx.fillPath()
        y += dash * 1.7
        dash *= 0.62
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

var images: [[String: String]] = []
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let px = points * scale
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        let data = drawIcon(size: CGFloat(px)).representation(using: .png, properties: [:])!
        try data.write(to: set.appendingPathComponent(name))
        images.append(["idiom": "mac", "size": "\(points)x\(points)", "scale": "\(scale)x", "filename": name])
    }
}
let contents: [String: Any] = ["images": images, "info": ["version": 1, "author": "xcode"]]
try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
    .write(to: set.appendingPathComponent("Contents.json"))
try #"{"info":{"version":1,"author":"xcode"}}"#.data(using: .utf8)!
    .write(to: set.deletingLastPathComponent().appendingPathComponent("Contents.json"))
print("Wrote \(images.count) icon sizes to \(set.path)")

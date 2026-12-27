// Draws the app icon and the DMG background with CoreGraphics. No dependencies.
//   swift Art/make-art.swift            # all icon sizes + DMG background, in the repo
//   swift Art/make-art.swift preview DIR  # a 256 px icon and a 1x background, in DIR
import AppKit
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: alpha)
}

func render(width: Int, height: Int, scale: CGFloat, _ draw: (CGContext) -> Void) -> CGImage {
    let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.scaleBy(x: scale, y: scale)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high
    draw(ctx)
    return ctx.makeImage()!
}

func write(_ images: [CGImage], to url: URL, type: UTType, dpi: [CGFloat] = []) {
    try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let dest = CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, images.count, nil)!
    for (i, image) in images.enumerated() {
        let d = i < dpi.count ? dpi[i] : 72
        let props: [CFString: Any] = [kCGImagePropertyDPIWidth: d, kCGImagePropertyDPIHeight: d,
                                      kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFCompression: 5]]  // LZW
        CGImageDestinationAddImage(dest, image, props as CFDictionary)
    }
    precondition(CGImageDestinationFinalize(dest), "could not write \(url.path)")
    print("wrote \(url.path)")
}

/// The icon, drawn on a 1024 × 1024 canvas (origin bottom left).
func drawIcon(_ c: CGContext) {
    // Body: Apple's 824 pt rounded square with a soft shadow.
    let body = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824),
                      cornerWidth: 185, cornerHeight: 185, transform: nil)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: rgb(0x000000, 0.35))
    c.addPath(body); c.setFillColor(rgb(0x3D4FD6)); c.fillPath()
    c.restoreGState()

    c.saveGState()
    c.addPath(body); c.clip()
    let bg = CGGradient(colorsSpace: nil, colors: [rgb(0x5B9BFF), rgb(0x3A45CF)] as CFArray, locations: [0, 1])!
    c.drawLinearGradient(bg, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
    let shine = CGGradient(colorsSpace: nil, colors: [rgb(0xFFFFFF, 0.18), rgb(0xFFFFFF, 0)] as CFArray, locations: [0, 1])!
    c.drawLinearGradient(shine, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 560), options: [])
    c.restoreGState()

    let cx: CGFloat = 410, cy: CGFloat = 512
    let ink = rgb(0x3A45CF)

    // Mouse.
    let mouse = CGRect(x: cx - 150, y: cy - 230, width: 300, height: 460)
    let mousePath = CGPath(roundedRect: mouse, cornerWidth: 150, cornerHeight: 150, transform: nil)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: rgb(0x10155A, 0.35))
    c.addPath(mousePath); c.setFillColor(rgb(0xFFFFFF)); c.fillPath()
    c.restoreGState()
    c.saveGState()
    c.addPath(mousePath); c.clip()
    let shade = CGGradient(colorsSpace: nil, colors: [rgb(0xFFFFFF), rgb(0xDDE4FF)] as CFArray, locations: [0, 1])!
    c.drawLinearGradient(shade, start: CGPoint(x: cx, y: mouse.maxY), end: CGPoint(x: cx, y: mouse.minY), options: [])
    // Button seams.
    c.setStrokeColor(rgb(0xB9C3F2)); c.setLineWidth(10)
    c.move(to: CGPoint(x: mouse.minX, y: cy + 80)); c.addLine(to: CGPoint(x: mouse.maxX, y: cy + 80))
    c.move(to: CGPoint(x: cx, y: cy + 80)); c.addLine(to: CGPoint(x: cx, y: mouse.maxY))
    c.strokePath()
    c.restoreGState()
    // Wheel.
    c.addPath(CGPath(roundedRect: CGRect(x: cx - 20, y: cy + 112, width: 40, height: 84),
                     cornerWidth: 20, cornerHeight: 20, transform: nil))
    c.setFillColor(ink); c.fillPath()

    // Curved double arrow on the right: scrolling goes both ways.
    let r: CGFloat = 330, span = 40 * CGFloat.pi / 180, width: CGFloat = 44
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -6), blur: 16, color: rgb(0x10155A, 0.3))
    c.beginTransparencyLayer(auxiliaryInfo: nil)
    c.setStrokeColor(rgb(0xFFFFFF)); c.setFillColor(rgb(0xFFFFFF))
    c.setLineWidth(width); c.setLineCap(.butt)
    c.addArc(center: CGPoint(x: cx, y: cy), radius: r, startAngle: -span, endAngle: span, clockwise: false)
    c.strokePath()
    for (angle, sign) in [(span, CGFloat(1)), (-span, CGFloat(-1))] {
        let p = CGPoint(x: cx + r * cos(angle), y: cy + r * sin(angle))
        let dir = CGPoint(x: -sin(angle) * sign, y: cos(angle) * sign)  // along the arc, outwards
        let n = CGPoint(x: cos(angle), y: sin(angle))                    // away from the centre
        let tip = CGPoint(x: p.x + dir.x * 78, y: p.y + dir.y * 78)
        let back = CGPoint(x: p.x - dir.x * 6, y: p.y - dir.y * 6)
        c.move(to: tip)
        c.addLine(to: CGPoint(x: back.x + n.x * 62, y: back.y + n.y * 62))
        c.addLine(to: CGPoint(x: back.x - n.x * 62, y: back.y - n.y * 62))
        c.closePath()
        c.fillPath()
    }
    c.endTransparencyLayer()
    c.restoreGState()
}

/// The DMG window background, 600 × 400 pt. Finder puts the app at (150, 190) and
/// Applications at (450, 190), measured from the top left (see release.sh).
func drawBackground(_ c: CGContext) {
    let bg = CGGradient(colorsSpace: nil, colors: [rgb(0xF7F8FF), rgb(0xE6EAFA)] as CFArray, locations: [0, 1])!
    c.drawLinearGradient(bg, start: CGPoint(x: 300, y: 400), end: CGPoint(x: 300, y: 0), options: [])

    // Arrow from the app to Applications, centred on the icons (y = 400 - 190).
    let y: CGFloat = 210
    c.setAlpha(0.75)  // one layer, so the line and head don't darken where they overlap
    c.beginTransparencyLayer(auxiliaryInfo: nil)
    c.setStrokeColor(rgb(0x4A5BDB)); c.setFillColor(rgb(0x4A5BDB))
    c.setLineWidth(8); c.setLineCap(.round)
    c.move(to: CGPoint(x: 240, y: y))
    c.addQuadCurve(to: CGPoint(x: 342, y: y), control: CGPoint(x: 291, y: y + 26))
    c.strokePath()
    c.move(to: CGPoint(x: 366, y: y - 4))
    c.addLine(to: CGPoint(x: 336, y: y + 16))
    c.addLine(to: CGPoint(x: 340, y: y - 18))
    c.closePath(); c.fillPath()
    c.endTransparencyLayer()
    c.setAlpha(1)

    let ns = NSGraphicsContext(cgContext: c, flipped: false)
    NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = ns
    let style = NSMutableParagraphStyle(); style.alignment = .center
    let text = NSAttributedString(string: "Drag Scroll Flipper to Applications to install", attributes: [
        .font: NSFont.systemFont(ofSize: 15, weight: .medium),
        .foregroundColor: NSColor(cgColor: rgb(0x555B78))!, .paragraphStyle: style])
    text.draw(in: CGRect(x: 0, y: 56, width: 600, height: 24))
    NSGraphicsContext.restoreGraphicsState()
}

/// A picture of the DMG window for the README: title bar, background, both icons and labels.
/// 680 × 512 pt, the window drawn at (40, 40) with a soft shadow around it.
func drawInstallPreview(_ c: CGContext) {
    let window = CGRect(x: 40, y: 40, width: 600, height: 428)
    let shape = CGPath(roundedRect: window, cornerWidth: 12, cornerHeight: 12, transform: nil)
    c.saveGState()
    c.setShadow(offset: CGSize(width: 0, height: -10), blur: 30, color: rgb(0x000000, 0.3))
    c.addPath(shape); c.setFillColor(rgb(0xFFFFFF)); c.fillPath()
    c.restoreGState()
    c.saveGState()
    c.addPath(shape); c.clip()
    // Content: the real background, then the icons where release.sh puts them.
    c.saveGState()
    c.translateBy(x: window.minX, y: window.minY)
    drawBackground(c)
    c.restoreGState()
    let ns = NSGraphicsContext(cgContext: c, flipped: false)
    NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = ns
    let top = window.minY + 400   // top of the content area
    let app = icon(256)
    c.draw(app, in: CGRect(x: window.minX + 150 - 64, y: top - 190 - 64, width: 128, height: 128))
    NSWorkspace.shared.icon(forFile: "/Applications")
        .draw(in: CGRect(x: window.minX + 450 - 64, y: top - 190 - 64, width: 128, height: 128))
    let style = NSMutableParagraphStyle(); style.alignment = .center
    for (x, name) in [(150.0, "Scroll Flipper"), (450.0, "Applications")] {
        NSAttributedString(string: name, attributes: [.font: NSFont.systemFont(ofSize: 13),
            .foregroundColor: NSColor(white: 0.15, alpha: 1), .paragraphStyle: style])
            .draw(in: CGRect(x: window.minX + x - 80, y: top - 190 - 64 - 24, width: 160, height: 18))
    }
    NSGraphicsContext.restoreGraphicsState()
    // Title bar.
    let bar = CGRect(x: window.minX, y: window.maxY - 28, width: 600, height: 28)
    c.setFillColor(rgb(0xECECEC)); c.fill(bar)
    c.setFillColor(rgb(0xD6D6D6)); c.fill(CGRect(x: bar.minX, y: bar.minY, width: 600, height: 1))
    for (i, color) in [0xFF5F57, 0xFEBC2E, 0x28C840].enumerated() {
        c.setFillColor(rgb(UInt32(color)))
        c.fillEllipse(in: CGRect(x: bar.minX + 20 + CGFloat(i) * 20, y: bar.maxY - 20, width: 12, height: 12))
    }
    NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = ns
    NSAttributedString(string: "Scroll Flipper", attributes: [.font: NSFont.systemFont(ofSize: 13, weight: .semibold),
        .foregroundColor: NSColor(white: 0.25, alpha: 1), .paragraphStyle: style])
        .draw(in: CGRect(x: bar.minX, y: bar.maxY - 22, width: 600, height: 18))
    NSGraphicsContext.restoreGraphicsState()
    c.restoreGState()
}

func icon(_ px: Int) -> CGImage {
    render(width: px, height: px, scale: CGFloat(px) / 1024, drawIcon)
}
func background(_ scale: Int) -> CGImage {
    render(width: 600 * scale, height: 400 * scale, scale: CGFloat(scale), drawBackground)
}

let args = CommandLine.arguments
if args.count > 2 && args[1] == "preview" {
    let dir = URL(fileURLWithPath: args[2])
    write([icon(256)], to: dir.appendingPathComponent("icon-256.png"), type: .png)
    write([icon(32)], to: dir.appendingPathComponent("icon-32.png"), type: .png)
    write([background(1)], to: dir.appendingPathComponent("dmg-background.png"), type: .png)
    write([render(width: 1360, height: 1024, scale: 2, drawInstallPreview)],
          to: dir.appendingPathComponent("install.png"), type: .png)
} else {
    let set = root.appendingPathComponent("Assets.xcassets/AppIcon.appiconset")
    var entries: [String] = []
    for size in [16, 32, 128, 256, 512] {
        for scale in [1, 2] {
            let name = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
            write([icon(size * scale)], to: set.appendingPathComponent(name), type: .png, dpi: [CGFloat(72 * scale)])
            entries.append("""
                    { "filename" : "\(name)", "idiom" : "mac", "scale" : "\(scale)x", "size" : "\(size)x\(size)" }
                """)
        }
    }
    let json = "{\n  \"images\" : [\n\(entries.joined(separator: ",\n"))\n  ],\n  \"info\" : { \"author\" : \"xcode\", \"version\" : 1 }\n}\n"
    try! json.write(to: set.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
    try! "{\n  \"info\" : { \"author\" : \"xcode\", \"version\" : 1 }\n}\n"
        .write(to: root.appendingPathComponent("Assets.xcassets/Contents.json"), atomically: true, encoding: .utf8)
    // One TIFF with both resolutions, so Finder picks the sharp one on Retina screens.
    write([background(1), background(2)], to: root.appendingPathComponent("Art/dmg-background.tiff"),
          type: .tiff, dpi: [72, 144])
    write([render(width: 1360, height: 1024, scale: 2, drawInstallPreview)],
          to: root.appendingPathComponent("Art/install.png"), type: .png, dpi: [144])
}

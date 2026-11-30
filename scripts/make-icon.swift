// Draws the app icon (the Drag mark on a dark rounded square) into the asset catalog.
// Run: swift scripts/make-icon.swift
import AppKit

let out = "App/WhySoSlow/Assets.xcassets/AppIcon.appiconset"

func render(_ px: Int) -> Data {
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let k = CGFloat(px) / 1024
    ctx.scaleBy(x: k, y: k)
    // Flip so y grows downward, matching the 24-unit grid of the menu-bar mark.
    ctx.translateBy(x: 0, y: 1024); ctx.scaleBy(x: 1, y: -1)

    // macOS icon grid: an 824 pt body with a 185 pt corner radius, centred in 1024.
    let body = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = CGPath(roundedRect: body, cornerWidth: 185, cornerHeight: 185, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 28, color: CGColor(gray: 0, alpha: 0.35))
    ctx.addPath(shape); ctx.setFillColor(CGColor(gray: 0.1, alpha: 1)); ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(shape); ctx.clip()
    let bg = CGGradient(colorsSpace: cs, colors: [
        CGColor(srgbRed: 0.20, green: 0.20, blue: 0.22, alpha: 1),
        CGColor(srgbRed: 0.07, green: 0.07, blue: 0.08, alpha: 1),
    ] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(bg, start: CGPoint(x: 512, y: 100), end: CGPoint(x: 512, y: 924), options: [])
    ctx.restoreGState()
    // Hairline highlight on the edge.
    ctx.addPath(shape); ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.10)); ctx.setLineWidth(3); ctx.strokePath()

    // The mark: 24-unit grid, scaled and centred on the body.
    let s: CGFloat = 25
    let ox = 512 - 11.6 * s, oy = 512 - 12 * s
    func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: ox + x * s, y: oy + y * s) }
    ctx.setLineWidth(2.2 * s); ctx.setLineCap(.round)

    let r: CGFloat = 6.4
    ctx.setStrokeColor(CGColor(gray: 1, alpha: 1))
    ctx.strokeEllipse(in: CGRect(origin: p(16 - r, 12 - r), size: CGSize(width: 2 * r * s, height: 2 * r * s)))

    // Three trail lines, orange fading out to the left like a motion trail.
    let orange = CGColor(srgbRed: 1, green: 0.62, blue: 0.04, alpha: 1)
    let trail = CGGradient(colorsSpace: cs, colors: [orange.copy(alpha: 0.15)!, orange] as CFArray, locations: [0, 1])!
    for (x0, x1, y) in [(2.2, 6.8, 7.8), (0.4, 6.4, 12), (3.0, 6.8, 16.2)] as [(CGFloat, CGFloat, CGFloat)] {
        ctx.saveGState()
        ctx.move(to: p(x0, y)); ctx.addLine(to: p(x1, y))
        ctx.replacePathWithStrokedPath(); ctx.clip()
        ctx.drawLinearGradient(trail, start: p(x0 - 1.1, y), end: p(x1 + 1.1, y), options: [])
        ctx.restoreGState()
    }
    return NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
}

try FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
var images: [String] = []
for pt in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(pt)x\(pt)\(scale == 2 ? "@2x" : "").png"
        try render(pt * scale).write(to: URL(fileURLWithPath: "\(out)/\(name)"))
        images.append(#"{"idiom":"mac","size":"\#(pt)x\#(pt)","scale":"\#(scale)x","filename":"\#(name)"}"#)
    }
}
let contents = #"{"images":[\#(images.joined(separator: ","))],"info":{"version":1,"author":"xcode"}}"#
try contents.write(toFile: "\(out)/Contents.json", atomically: true, encoding: .utf8)
try #"{"info":{"version":1,"author":"xcode"}}"#.write(toFile: "App/WhySoSlow/Assets.xcassets/Contents.json", atomically: true, encoding: .utf8)
print("wrote \(images.count) icons to \(out)")

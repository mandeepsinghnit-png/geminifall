#!/usr/bin/env swift
// Generate GeminiFall's macOS AppIcon.icns: midnight sapphire squircle with a
// Gemini sapphire-to-violet Drop mark and four-point sparkle accent.
// Usage: swift app/scripts/make_icon.swift [output.icns]
import AppKit
import CoreGraphics
import Foundation

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "app/Resources/AppIcon.icns"

func color(_ hex: UInt32, alpha: CGFloat = 1.0) -> CGColor {
    CGColor(
        colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
        components: [
            CGFloat((hex >> 16) & 0xFF) / 255.0,
            CGFloat((hex >> 8) & 0xFF) / 255.0,
            CGFloat(hex & 0xFF) / 255.0,
            alpha,
        ]
    )!
}

func drawSparkle(in ctx: CGContext, center: CGPoint, radius r: CGFloat) {
    let inner = r * 0.24
    let path = CGMutablePath()
    path.move(to: CGPoint(x: center.x, y: center.y - r))
    path.addQuadCurve(to: CGPoint(x: center.x + r, y: center.y),
                      control: CGPoint(x: center.x + inner, y: center.y - inner))
    path.addQuadCurve(to: CGPoint(x: center.x, y: center.y + r),
                      control: CGPoint(x: center.x + inner, y: center.y + inner))
    path.addQuadCurve(to: CGPoint(x: center.x - r, y: center.y),
                      control: CGPoint(x: center.x - inner, y: center.y + inner))
    path.addQuadCurve(to: CGPoint(x: center.x, y: center.y - r),
                      control: CGPoint(x: center.x - inner, y: center.y - inner))
    path.closeSubpath()
    ctx.addPath(path)
    ctx.setFillColor(color(0xFFFFFF, alpha: 0.94))
    ctx.fillPath()
}

func drawIcon(size px: Int) -> NSBitmapImageRep {
    let s = CGFloat(px)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: px,
        pixelsHigh: px,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: s, height: s)

    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!.cgContext
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!

    // Flip to top-left origin so DropShape coordinates match SwiftUI directly.
    ctx.translateBy(x: 0, y: s)
    ctx.scaleBy(x: 1, y: -1)

    // Standard macOS Big Sur+ icon inset (~9.7% margin, continuous-feel rounded rect).
    let inset = s * (100.0 / 1024.0)
    let box = CGRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
    let radius = box.width * 0.225
    let squircle = CGPath(roundedRect: box, cornerWidth: radius, cornerHeight: radius, transform: nil)

    // Subtle outer elevation shadow.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.018), blur: s * 0.032, color: color(0x000000, alpha: 0.34))
    ctx.addPath(squircle)
    ctx.setFillColor(color(0x0B1026))
    ctx.fillPath()
    ctx.restoreGState()

    // Clip to squircle for background + glow + rim.
    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.clip()

    // Deep Gemini midnight gradient background.
    let bgGrad = CGGradient(
        colorsSpace: cs,
        colors: [color(0x16204A), color(0x0E1533), color(0x080C1F)] as CFArray,
        locations: [0.0, 0.55, 1.0]
    )!
    ctx.drawLinearGradient(
        bgGrad,
        start: CGPoint(x: box.minX, y: box.minY),
        end: CGPoint(x: box.maxX, y: box.maxY),
        options: []
    )

    // Soft Gemini sapphire + violet ambient glow behind the Drop.
    let glowGrad = CGGradient(
        colorsSpace: cs,
        colors: [color(0x5275FF, alpha: 0.38), color(0x8C5BFF, alpha: 0.16), color(0x4268FF, alpha: 0.0)] as CFArray,
        locations: [0.0, 0.48, 1.0]
    )!
    let glowCenter = CGPoint(x: box.midX + box.width * 0.04, y: box.midY + box.height * 0.05)
    ctx.drawRadialGradient(
        glowGrad,
        startCenter: glowCenter,
        startRadius: 0,
        endCenter: glowCenter,
        endRadius: box.width * 0.60,
        options: []
    )

    // Subtle crisp glass inner rim.
    ctx.addPath(squircle)
    ctx.setStrokeColor(color(0xFFFFFF, alpha: 0.16))
    ctx.setLineWidth(max(1.0, s * 0.008))
    ctx.strokePath()

    // DropShape geometry (28x28 box: tip (3,3), tangent (18.43,7.34), circle (16,16) r=9).
    let dropBoxSize = box.width * 0.72
    let dropOrigin = CGPoint(
        x: box.midX - dropBoxSize * 0.50,
        y: box.midY - dropBoxSize * 0.50
    )
    let k = dropBoxSize / 28.0
    func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        CGPoint(x: dropOrigin.x + x * k, y: dropOrigin.y + y * k)
    }

    let dropPath = CGMutablePath()
    dropPath.move(to: pt(3, 3))
    dropPath.addLine(to: pt(18.43, 7.34))
    let c = pt(16, 16)
    let a0 = atan2(7.34 - 16.0, 18.43 - 16.0)
    let a1 = atan2(18.43 - 16.0, 7.34 - 16.0)
    dropPath.addArc(center: c, radius: 9.0 * k, startAngle: a0, endAngle: a1, clockwise: false)
    dropPath.closeSubpath()

    // Drop shadow under the Drop mark.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.02), blur: s * 0.05, color: color(0x4268FF, alpha: 0.48))
    ctx.addPath(dropPath)
    ctx.setFillColor(color(0x3B5BFF))
    ctx.fillPath()
    ctx.restoreGState()

    // Gemini sapphire-to-violet gradient fill on the Drop.
    ctx.saveGState()
    ctx.addPath(dropPath)
    ctx.clip()
    let dropGrad = CGGradient(
        colorsSpace: cs,
        colors: [color(0x7FA4FF), color(0x3B5BFF), color(0x7C4DFF)] as CFArray,
        locations: [0.0, 0.52, 1.0]
    )!
    ctx.drawLinearGradient(
        dropGrad,
        start: pt(3, 3),
        end: pt(24, 24),
        options: []
    )

    // Tilted specular highlight pill.
    ctx.saveGState()
    let specCenter = pt(13.6, 13.8)
    ctx.translateBy(x: specCenter.x, y: specCenter.y)
    ctx.rotate(by: -CGFloat.pi / 4.0)
    let specRect = CGRect(x: -4.2 * k, y: -2.4 * k, width: 8.4 * k, height: 4.8 * k)
    ctx.setFillColor(color(0xFFFFFF, alpha: 0.30))
    ctx.fillEllipse(in: specRect)
    ctx.restoreGState()

    ctx.restoreGState()  // unclip drop

    // Subtle crisp edge around the Drop for legibility at 16px/32px.
    ctx.addPath(dropPath)
    ctx.setStrokeColor(color(0xFFFFFF, alpha: 0.28))
    ctx.setLineWidth(max(0.75, s * 0.005))
    ctx.strokePath()

    // Four-point Gemini star sparkle accent.
    drawSparkle(in: ctx, center: pt(21.2, 6.2), radius: 3.1 * k)

    ctx.restoreGState()  // unclip squircle
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let fm = FileManager.default
let tmpDir = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("GeminiFall-\(ProcessInfo.processInfo.processIdentifier).iconset")
try? fm.removeItem(at: tmpDir)
try fm.createDirectory(at: tmpDir, withIntermediateDirectories: true)

let specs: [(String, Int)] = [16, 32, 128, 256, 512].flatMap { pt in
    [1, 2].map { scale in ("icon_\(pt)x\(pt)\(scale == 2 ? "@" + "2x" : "").png", pt * scale) }
}

for (name, px) in specs {
    let rep = drawIcon(size: px)
    let data = rep.representation(using: .png, properties: [:])!
    try data.write(to: tmpDir.appendingPathComponent(name))
}

let outURL = URL(fileURLWithPath: outPath)
try fm.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)

let proc = Process()
proc.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
proc.arguments = ["-c", "icns", tmpDir.path, "-o", outURL.path]
try proc.run()
proc.waitUntilExit()
guard proc.terminationStatus == 0 else {
    fputs("iconutil failed with status \(proc.terminationStatus)\n", stderr)
    exit(1)
}

if let preview = ProcessInfo.processInfo.environment["GEMINIFALL_ICON_PREVIEW"]
    ?? ProcessInfo.processInfo.environment["FREEFALL_ICON_PREVIEW"], !preview.isEmpty {
    try? fm.removeItem(atPath: preview)
    try fm.copyItem(at: tmpDir.appendingPathComponent("icon_512x512.png"), to: URL(fileURLWithPath: preview))
}

try? fm.removeItem(at: tmpDir)
print("wrote \(outURL.path)")

// Renders the HonestTime app icon (1024 × 1024 PNG) on Apple's macOS icon grid.
// Usage: swift scripts/render-app-icon.swift Resources/AppIcon.png
// The PNG is the source for the app icon; scripts/build.sh turns it into AppIcon.icns.
import AppKit
import SwiftUI

let canvas: CGFloat = 1024
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)   // Apple grid: 824 pt rounded square, 100 pt margin
let cornerRadius: CGFloat = 185.4

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(canvas), pixelsHigh: Int(canvas), bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext
let space = CGColorSpace(name: CGColorSpace.sRGB)!

// Continuous ("squircle") corners like Apple's icon shape.
let tilePath = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).path(in: tile).cgPath

// 1. Drop shadow below the tile.
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 28, color: color(0x000000, 0.35))
ctx.addPath(tilePath); ctx.setFillColor(color(0x0E131D)); ctx.fillPath()
ctx.restoreGState()

// 2. Tile: deep midnight gradient, lighter at the top.
ctx.saveGState()
ctx.addPath(tilePath); ctx.clip()
let background = CGGradient(colorsSpace: space, colors: [color(0x2A3447), color(0x141A26), color(0x0A0E15)] as CFArray,
                            locations: [0, 0.55, 1])!
ctx.drawLinearGradient(background, start: CGPoint(x: 512, y: tile.maxY), end: CGPoint(x: 512, y: tile.minY), options: [])
// Soft sheen in the upper half.
let sheen = CGGradient(colorsSpace: space, colors: [color(0xFFFFFF, 0.10), color(0xFFFFFF, 0)] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(sheen, startCenter: CGPoint(x: 512, y: 860), startRadius: 0,
                       endCenter: CGPoint(x: 512, y: 860), endRadius: 520, options: [])
ctx.restoreGState()

// 3. Fine bezel along the tile edge.
ctx.saveGState()
ctx.addPath(tilePath); ctx.setStrokeColor(color(0xFFFFFF, 0.10)); ctx.setLineWidth(3); ctx.strokePath()
ctx.restoreGState()

// 4. Dial ring (track).
let center = CGPoint(x: 512, y: 512)
let radius: CGFloat = 255
let lineWidth: CGFloat = 54
ctx.saveGState()
ctx.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: false)
ctx.setStrokeColor(color(0xFFFFFF, 0.13)); ctx.setLineWidth(lineWidth); ctx.strokePath()
ctx.restoreGState()

// 5. Progress arc in champagne gold, clockwise from 12 o'clock over 75 %.
let start = CGFloat.pi / 2
let end = start - 0.75 * 2 * .pi
ctx.saveGState()
ctx.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: true)
ctx.setLineWidth(lineWidth); ctx.setLineCap(.round)
ctx.replacePathWithStrokedPath(); ctx.clip()
let gold = CGGradient(colorsSpace: space, colors: [color(0xF7E3B5), color(0xD9B36C), color(0xB98D45)] as CFArray,
                      locations: [0, 0.5, 1])!
ctx.drawLinearGradient(gold, start: CGPoint(x: 300, y: 800), end: CGPoint(x: 720, y: 230), options: [])
ctx.restoreGState()

NSGraphicsContext.current = nil
try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))

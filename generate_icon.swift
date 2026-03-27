#!/usr/bin/env swift

import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let cgSize = CGSize(width: size, height: size)

let colorSpace = CGColorSpaceCreateDeviceRGB()
let context = CGContext(
    data: nil,
    width: size,
    height: size,
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
)!

// Flip coordinate system
context.translateBy(x: 0, y: CGFloat(size))
context.scaleBy(x: 1, y: -1)

let rect = CGRect(x: 0, y: 0, width: size, height: size)

// MARK: - Background gradient (dark charcoal to near-black)
let gradientColors = [
    CGColor(red: 0.12, green: 0.12, blue: 0.15, alpha: 1.0),
    CGColor(red: 0.06, green: 0.06, blue: 0.08, alpha: 1.0)
] as CFArray
let gradient = CGGradient(colorsSpace: colorSpace, colors: gradientColors, locations: [0.0, 1.0])!
context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: CGFloat(size), y: CGFloat(size)), options: [])

// MARK: - Subtle radial glow behind the icon
let glowColors = [
    CGColor(red: 1.0, green: 0.45, blue: 0.1, alpha: 0.15),
    CGColor(red: 1.0, green: 0.45, blue: 0.1, alpha: 0.0)
] as CFArray
let glowGradient = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0])!
context.drawRadialGradient(
    glowGradient,
    startCenter: CGPoint(x: size/2, y: size/2),
    startRadius: 0,
    endCenter: CGPoint(x: size/2, y: size/2),
    endRadius: CGFloat(size) * 0.55,
    options: []
)

// MARK: - Draw progress ring (arc)
let centerX = CGFloat(size) / 2
let centerY = CGFloat(size) / 2
let ringRadius: CGFloat = 310
let ringWidth: CGFloat = 56

// Background ring
context.setStrokeColor(CGColor(red: 1.0, green: 0.5, blue: 0.15, alpha: 0.12))
context.setLineWidth(ringWidth)
context.setLineCap(.round)
context.addArc(center: CGPoint(x: centerX, y: centerY), radius: ringRadius, startAngle: 0, endAngle: .pi * 2, clockwise: false)
context.strokePath()

// Orange gradient arc (about 75% of circle)
let arcStart: CGFloat = -.pi / 2  // top
let arcEnd: CGFloat = .pi * 1.0   // 75%

// Draw the arc with gradient effect using multiple small segments
let segments = 80
for i in 0..<segments {
    let t = CGFloat(i) / CGFloat(segments)
    let angle1 = arcStart + t * (arcEnd - arcStart)
    let angle2 = arcStart + (t + 1.0 / CGFloat(segments)) * (arcEnd - arcStart)

    // Gradient from orange-yellow to deep orange
    let r = 1.0
    let g = 0.55 - t * 0.2
    let b = 0.1 + t * 0.05

    context.setStrokeColor(CGColor(red: r, green: g, blue: b, alpha: 1.0))
    context.setLineWidth(ringWidth)
    context.setLineCap(.round)
    context.addArc(center: CGPoint(x: centerX, y: centerY), radius: ringRadius, startAngle: angle1, endAngle: angle2, clockwise: false)
    context.strokePath()
}

// Glow at the tip of the arc
let tipAngle = arcEnd
let tipX = centerX + ringRadius * cos(tipAngle)
let tipY = centerY + ringRadius * sin(tipAngle)

let tipGlowColors = [
    CGColor(red: 1.0, green: 0.4, blue: 0.1, alpha: 0.5),
    CGColor(red: 1.0, green: 0.4, blue: 0.1, alpha: 0.0)
] as CFArray
let tipGlow = CGGradient(colorsSpace: colorSpace, colors: tipGlowColors, locations: [0.0, 1.0])!
context.drawRadialGradient(
    tipGlow,
    startCenter: CGPoint(x: tipX, y: tipY),
    startRadius: 0,
    endCenter: CGPoint(x: tipX, y: tipY),
    endRadius: 50,
    options: []
)

// MARK: - Draw flame icon in center
// Stylized flame using bezier-like paths
let flameScale: CGFloat = 2.8
let flameCenterX = centerX
let flameCenterY = centerY + 15

context.saveGState()
context.translateBy(x: flameCenterX, y: flameCenterY)
context.scaleBy(x: flameScale, y: flameScale)

// Main flame shape
let flamePath = CGMutablePath()
flamePath.move(to: CGPoint(x: 0, y: -70))
flamePath.addCurve(to: CGPoint(x: 45, y: -15), control1: CGPoint(x: 30, y: -55), control2: CGPoint(x: 50, y: -35))
flamePath.addCurve(to: CGPoint(x: 50, y: 30), control1: CGPoint(x: 50, y: 5), control2: CGPoint(x: 55, y: 20))
flamePath.addCurve(to: CGPoint(x: 0, y: 60), control1: CGPoint(x: 45, y: 50), control2: CGPoint(x: 25, y: 60))
flamePath.addCurve(to: CGPoint(x: -50, y: 30), control1: CGPoint(x: -25, y: 60), control2: CGPoint(x: -45, y: 50))
flamePath.addCurve(to: CGPoint(x: -45, y: -15), control1: CGPoint(x: -55, y: 20), control2: CGPoint(x: -50, y: 5))
flamePath.addCurve(to: CGPoint(x: 0, y: -70), control1: CGPoint(x: -50, y: -35), control2: CGPoint(x: -30, y: -55))
flamePath.closeSubpath()

// Flame gradient fill
context.addPath(flamePath)
context.clip()

let flameGradColors = [
    CGColor(red: 1.0, green: 0.75, blue: 0.2, alpha: 1.0),
    CGColor(red: 1.0, green: 0.45, blue: 0.1, alpha: 1.0),
    CGColor(red: 0.9, green: 0.25, blue: 0.05, alpha: 1.0)
] as CFArray
let flameGrad = CGGradient(colorsSpace: colorSpace, colors: flameGradColors, locations: [0.0, 0.5, 1.0])!
context.drawLinearGradient(
    flameGrad,
    start: CGPoint(x: 0, y: -70),
    end: CGPoint(x: 0, y: 60),
    options: []
)

context.restoreGState()

// Inner flame (lighter)
context.saveGState()
context.translateBy(x: flameCenterX, y: flameCenterY)
context.scaleBy(x: flameScale * 0.5, y: flameScale * 0.5)

let innerFlame = CGMutablePath()
innerFlame.move(to: CGPoint(x: 0, y: -40))
innerFlame.addCurve(to: CGPoint(x: 25, y: 0), control1: CGPoint(x: 18, y: -30), control2: CGPoint(x: 28, y: -15))
innerFlame.addCurve(to: CGPoint(x: 0, y: 40), control1: CGPoint(x: 22, y: 20), control2: CGPoint(x: 12, y: 35))
innerFlame.addCurve(to: CGPoint(x: -25, y: 0), control1: CGPoint(x: -12, y: 35), control2: CGPoint(x: -22, y: 20))
innerFlame.addCurve(to: CGPoint(x: 0, y: -40), control1: CGPoint(x: -28, y: -15), control2: CGPoint(x: -18, y: -30))
innerFlame.closeSubpath()

context.addPath(innerFlame)
context.clip()

let innerGradColors = [
    CGColor(red: 1.0, green: 0.95, blue: 0.6, alpha: 1.0),
    CGColor(red: 1.0, green: 0.7, blue: 0.2, alpha: 1.0)
] as CFArray
let innerGrad = CGGradient(colorsSpace: colorSpace, colors: innerGradColors, locations: [0.0, 1.0])!
context.drawLinearGradient(
    innerGrad,
    start: CGPoint(x: 0, y: -40),
    end: CGPoint(x: 0, y: 40),
    options: []
)

context.restoreGState()

// MARK: - Save to file
let cgImage = context.makeImage()!
let outputPath = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "AppIcon.png"
let url = URL(fileURLWithPath: outputPath)
let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, cgImage, nil)
CGImageDestinationFinalize(dest)

print("Icon saved to \(outputPath)")

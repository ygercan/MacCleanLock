#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

guard CommandLine.arguments.count == 2 else {
    fputs("Usage: generate-icon.swift <output-AppIcon.icns>\n", stderr)
    exit(1)
}

let outputICNS = URL(fileURLWithPath: CommandLine.arguments[1])
let fileManager = FileManager.default
let tempDir = fileManager.temporaryDirectory.appendingPathComponent("MacCleanLockIcon-\(UUID().uuidString)")
let iconsetDir = tempDir.appendingPathComponent("AppIcon.iconset")

do {
    try fileManager.createDirectory(at: iconsetDir, withIntermediateDirectories: true)
} catch {
    fputs("Failed to create iconset directory: \(error)\n", stderr)
    exit(1)
}

defer {
    try? fileManager.removeItem(at: tempDir)
}

func renderIcon(size: Int) -> Data? {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        return nil
    }
    rep.size = NSSize(width: size, height: size)

    NSGraphicsContext.saveGraphicsState()
    guard let nsContext = NSGraphicsContext(bitmapImageRep: rep) else {
        NSGraphicsContext.restoreGraphicsState()
        return nil
    }
    NSGraphicsContext.current = nsContext
    let ctx = nsContext.cgContext
    let s = CGFloat(size)

    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    // macOS rounded-square inset (matches Apple Human Interface Guidelines proportions)
    let inset = s * 0.088
    let rect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let cornerRadius = rect.width * 0.2237
    let squircle = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

    // Subtle soft drop shadow for depth at larger sizes
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -s * 0.018),
        blur: s * 0.04,
        color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.42)
    )
    ctx.addPath(squircle)
    ctx.setFillColor(CGColor(red: 0.05, green: 0.07, blue: 0.11, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // Background obsidian gradient clipped to squircle
    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.clip()

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let bgColors = [
        CGColor(red: 0.051, green: 0.067, blue: 0.102, alpha: 1.0), // #0D111A
        CGColor(red: 0.106, green: 0.137, blue: 0.212, alpha: 1.0)  // #1B2336
    ] as CFArray
    if let bgGradient = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(
            bgGradient,
            start: CGPoint(x: rect.midX, y: rect.minY),
            end: CGPoint(x: rect.midX, y: rect.maxY),
            options: []
        )
    }

    // Soft ice-cyan radial glow behind the padlock
    let glowColors = [
        CGColor(red: 0.22, green: 0.78, blue: 0.96, alpha: 0.28),
        CGColor(red: 0.22, green: 0.78, blue: 0.96, alpha: 0.0)
    ] as CFArray
    if let glowGradient = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0]) {
        let center = CGPoint(x: s * 0.5, y: s * 0.50)
        ctx.drawRadialGradient(
            glowGradient,
            startCenter: center,
            startRadius: 0,
            endCenter: center,
            endRadius: s * 0.36,
            options: []
        )
    }
    ctx.restoreGState()

    // Crisp inner rim border
    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.setStrokeColor(CGColor(red: 0.55, green: 0.80, blue: 0.95, alpha: 0.24))
    ctx.setLineWidth(max(1.0, s * 0.012))
    ctx.strokePath()
    ctx.restoreGState()

    // Padlock shackle
    let shackleWidth = s * 0.26
    let shackleHeight = s * 0.22
    let shackleLineWidth = max(1.5, s * 0.056)
    let shackleBaseY = s * 0.49
    let shackleRadius = shackleWidth * 0.5

    ctx.saveGState()
    let shacklePath = CGMutablePath()
    shacklePath.move(to: CGPoint(x: s * 0.5 - shackleRadius, y: shackleBaseY))
    shacklePath.addLine(to: CGPoint(x: s * 0.5 - shackleRadius, y: shackleBaseY + shackleHeight - shackleRadius))
    shacklePath.addArc(
        center: CGPoint(x: s * 0.5, y: shackleBaseY + shackleHeight - shackleRadius),
        radius: shackleRadius,
        startAngle: .pi,
        endAngle: 0,
        clockwise: true
    )
    shacklePath.addLine(to: CGPoint(x: s * 0.5 + shackleRadius, y: shackleBaseY))
    ctx.addPath(shacklePath)
    ctx.setLineWidth(shackleLineWidth)
    ctx.setLineCap(.round)
    ctx.setStrokeColor(CGColor(red: 0.42, green: 0.88, blue: 0.98, alpha: 0.96))
    ctx.strokePath()
    ctx.restoreGState()

    // Padlock body
    let bodyWidth = s * 0.44
    let bodyHeight = s * 0.34
    let bodyRect = CGRect(
        x: (s - bodyWidth) * 0.5,
        y: s * 0.23,
        width: bodyWidth,
        height: bodyHeight
    )
    let bodyPath = CGPath(
        roundedRect: bodyRect,
        cornerWidth: s * 0.075,
        cornerHeight: s * 0.075,
        transform: nil
    )

    ctx.saveGState()
    ctx.addPath(bodyPath)
    ctx.clip()
    let bodyColors = [
        CGColor(red: 0.78, green: 0.95, blue: 1.0, alpha: 1.0),
        CGColor(red: 0.22, green: 0.76, blue: 0.96, alpha: 1.0)
    ] as CFArray
    if let bodyGradient = CGGradient(colorsSpace: colorSpace, colors: bodyColors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(
            bodyGradient,
            start: CGPoint(x: bodyRect.midX, y: bodyRect.maxY),
            end: CGPoint(x: bodyRect.midX, y: bodyRect.minY),
            options: []
        )
    }
    ctx.restoreGState()

    // Keyhole cutout
    ctx.saveGState()
    ctx.setFillColor(CGColor(red: 0.06, green: 0.09, blue: 0.14, alpha: 0.95))
    let dotRadius = s * 0.044
    let dotCenter = CGPoint(x: s * 0.5, y: bodyRect.midY + s * 0.025)
    ctx.fillEllipse(in: CGRect(
        x: dotCenter.x - dotRadius,
        y: dotCenter.y - dotRadius,
        width: dotRadius * 2,
        height: dotRadius * 2
    ))
    let stemRect = CGRect(
        x: s * 0.5 - s * 0.022,
        y: bodyRect.midY - s * 0.082,
        width: s * 0.044,
        height: s * 0.095
    )
    let stemPath = CGPath(roundedRect: stemRect, cornerWidth: s * 0.02, cornerHeight: s * 0.02, transform: nil)
    ctx.addPath(stemPath)
    ctx.fillPath()
    ctx.restoreGState()

    // Minimalist four-point sparkles (top-right & bottom-left)
    func drawSparkle(center: CGPoint, radius: CGFloat, alpha: CGFloat) {
        let inner = radius * 0.26
        let path = CGMutablePath()
        path.move(to: CGPoint(x: center.x, y: center.y + radius))
        path.addQuadCurve(to: CGPoint(x: center.x + radius, y: center.y), control: CGPoint(x: center.x + inner, y: center.y + inner))
        path.addQuadCurve(to: CGPoint(x: center.x, y: center.y - radius), control: CGPoint(x: center.x + inner, y: center.y - inner))
        path.addQuadCurve(to: CGPoint(x: center.x - radius, y: center.y), control: CGPoint(x: center.x - inner, y: center.y - inner))
        path.addQuadCurve(to: CGPoint(x: center.x, y: center.y + radius), control: CGPoint(x: center.x - inner, y: center.y + inner))
        path.closeSubpath()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.setFillColor(CGColor(red: 0.90, green: 0.98, blue: 1.0, alpha: alpha))
        ctx.fillPath()
        ctx.restoreGState()
    }

    drawSparkle(center: CGPoint(x: s * 0.75, y: s * 0.74), radius: s * 0.075, alpha: 0.95)
    drawSparkle(center: CGPoint(x: s * 0.25, y: s * 0.67), radius: s * 0.042, alpha: 0.75)

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

let entries: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (filename, size) in entries {
    guard let pngData = renderIcon(size: size) else {
        fputs("Failed to render \(filename)\n", stderr)
        exit(1)
    }
    do {
        try pngData.write(to: iconsetDir.appendingPathComponent(filename))
    } catch {
        fputs("Failed to write \(filename): \(error)\n", stderr)
        exit(1)
    }
}

let parentDir = outputICNS.deletingLastPathComponent()
try? fileManager.createDirectory(at: parentDir, withIntermediateDirectories: true)

let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", iconsetDir.path, "-o", outputICNS.path]

do {
    try process.run()
    process.waitUntilExit()
} catch {
    fputs("Failed to invoke iconutil: \(error)\n", stderr)
    exit(1)
}

if process.terminationStatus != 0 {
    fputs("iconutil exited with status \(process.terminationStatus)\n", stderr)
    exit(process.terminationStatus)
}

print("Generated icon: \(outputICNS.path)")

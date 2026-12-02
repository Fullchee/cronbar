#!/usr/bin/env swift  // Draws the app icon to assets/icon.png (1024×1024). Usage: scripts/make-icon.swift
import AppKit

let size = 1024.0
let canvas = NSRect(x: 0, y: 0, width: size, height: size)
// Apple's macOS icon grid: an 824-point body centred on a 1024 canvas.
let body = canvas.insetBy(dx: 100, dy: 100)

func color(_ hex: UInt32, alpha: Double = 1) -> NSColor {
    NSColor(
        srgbRed: Double((hex >> 16) & 0xFF) / 255,
        green: Double((hex >> 8) & 0xFF) / 255,
        blue: Double(hex & 0xFF) / 255,
        alpha: alpha
    )
}

let image = NSImage(size: canvas.size, flipped: false) { _ in
    // Body with a soft drop shadow.
    let bodyPath = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = color(0x000000, alpha: 0.35)
    shadow.shadowOffset = NSSize(width: 0, height: -12)
    shadow.shadowBlurRadius = 28
    shadow.set()
    color(0x1B2550).setFill()
    bodyPath.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    bodyPath.addClip()
    NSGradient(starting: color(0x3B4FA8), ending: color(0x141B3C))?.draw(in: body, angle: -90)

    // Menu bar strip along the top, with a highlighted item on the right.
    let bar = NSRect(x: body.minX, y: body.maxY - 96, width: body.width, height: 96)
    color(0xFFFFFF, alpha: 0.16).setFill()
    bar.fill()
    color(0xFFFFFF, alpha: 0.85).setFill()
    for index in 0..<3 {
        let x = body.minX + 70 + Double(index) * 90
        NSBezierPath(roundedRect: NSRect(x: x, y: bar.midY - 9, width: 64, height: 18), xRadius: 9, yRadius: 9).fill()
    }
    color(0xFFFFFF, alpha: 0.28).setFill()
    NSBezierPath(
        roundedRect: NSRect(x: body.maxX - 170, y: bar.minY + 14, width: 110, height: 68), xRadius: 18, yRadius: 18
    )
    .fill()
    NSGraphicsContext.restoreGraphicsState()

    // Clock face.
    let centre = NSPoint(x: body.midX, y: body.midY - 48)
    let radius = 230.0
    let face = NSBezierPath(
        ovalIn: NSRect(x: centre.x - radius, y: centre.y - radius, width: radius * 2, height: radius * 2))
    color(0xF7F8FC).setFill()
    face.fill()

    // Hour ticks.
    color(0x1B2550, alpha: 0.55).setStroke()
    for hour in 0..<12 {
        let angle = Double(hour) * .pi / 6
        let tick = NSBezierPath()
        tick.lineWidth = hour % 3 == 0 ? 16 : 9
        tick.lineCapStyle = .round
        let outer = radius - 34
        let inner = radius - (hour % 3 == 0 ? 78 : 62)
        tick.move(to: NSPoint(x: centre.x + cos(angle) * inner, y: centre.y + sin(angle) * inner))
        tick.line(to: NSPoint(x: centre.x + cos(angle) * outer, y: centre.y + sin(angle) * outer))
        tick.stroke()
    }

    // Hands at 10:10.
    func hand(angleDegrees: Double, length: Double, width: Double, hex: UInt32) {
        let angle = angleDegrees * .pi / 180
        let path = NSBezierPath()
        path.lineWidth = width
        path.lineCapStyle = .round
        path.move(to: centre)
        path.line(to: NSPoint(x: centre.x + cos(angle) * length, y: centre.y + sin(angle) * length))
        color(hex).setStroke()
        path.stroke()
    }
    hand(angleDegrees: 150, length: 120, width: 30, hex: 0x1B2550)
    hand(angleDegrees: 30, length: 170, width: 22, hex: 0x1B2550)
    color(0xFF8A3D).setFill()
    NSBezierPath(ovalIn: NSRect(x: centre.x - 26, y: centre.y - 26, width: 52, height: 52)).fill()

    // Loop arrow around the clock: launchd jobs repeat.
    let ringRadius = radius + 62
    let ring = NSBezierPath()
    ring.appendArc(withCenter: centre, radius: ringRadius, startAngle: 65, endAngle: 118, clockwise: true)
    ring.lineWidth = 40
    ring.lineCapStyle = .butt
    color(0xFF8A3D).setStroke()
    ring.stroke()

    // Arrowhead at the arc's end, pointing clockwise.
    let tipAngle = 118.0 * .pi / 180
    let tip = NSPoint(x: centre.x + cos(tipAngle) * ringRadius, y: centre.y + sin(tipAngle) * ringRadius)
    let along = NSPoint(x: sin(tipAngle), y: -cos(tipAngle))
    let outward = NSPoint(x: cos(tipAngle), y: sin(tipAngle))
    let head = NSBezierPath()
    head.move(to: NSPoint(x: tip.x + along.x * 80, y: tip.y + along.y * 80))
    head.line(to: NSPoint(x: tip.x - along.x * 2 + outward.x * 58, y: tip.y - along.y * 2 + outward.y * 58))
    head.line(to: NSPoint(x: tip.x - along.x * 2 - outward.x * 58, y: tip.y - along.y * 2 - outward.y * 58))
    head.close()
    color(0xFF8A3D).setFill()
    head.fill()

    // Green status dot: all jobs fine.
    let dot = NSRect(x: body.maxX - 200, y: body.minY + 70, width: 110, height: 110)
    color(0x141B3C).setFill()
    NSBezierPath(ovalIn: dot.insetBy(dx: -14, dy: -14)).fill()
    color(0x34C759).setFill()
    NSBezierPath(ovalIn: dot).fill()
    return true
}

guard
    let tiff = image.tiffRepresentation,
    let bitmap = NSBitmapImageRep(data: tiff),
    let png = bitmap.representation(using: .png, properties: [:])
else {
    fatalError("could not render the icon")
}
let output = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "../assets/icon.png")
try FileManager.default.createDirectory(at: output.deletingLastPathComponent(), withIntermediateDirectories: true)
try png.write(to: output.standardized)
print(output.standardized.path)

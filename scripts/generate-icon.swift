#!/usr/bin/env swift
import AppKit
import Foundation

guard CommandLine.arguments.count > 1 else {
    fputs("Usage: generate-icon.swift <output-png-path>\n", stderr)
    exit(1)
}

let outputPath = CommandLine.arguments[1]
let size = NSSize(width: 1024, height: 1024)
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(size.width),
    pixelsHigh: Int(size.height),
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!

NSGraphicsContext.saveGraphicsState()
let ctx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = ctx
let cg = ctx.cgContext

// Rounded macOS squircle background
let rect = CGRect(x: 64, y: 64, width: 896, height: 896)
let bgPath = CGPath(roundedRect: rect, cornerWidth: 210, cornerHeight: 210, transform: nil)
cg.saveGState()
cg.addPath(bgPath)
cg.clip()

let bgColors = [
    NSColor(red: 0.05, green: 0.07, blue: 0.12, alpha: 1).cgColor,
    NSColor(red: 0.02, green: 0.03, blue: 0.06, alpha: 1).cgColor
] as CFArray
let bgGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: bgColors, locations: [0, 1])!
cg.drawLinearGradient(bgGrad, start: CGPoint(x: 512, y: 960), end: CGPoint(x: 512, y: 64), options: [])

// Top notch pill accent inside icon
let notchRect = CGRect(x: 332, y: 848, width: 360, height: 120)
let notchPath = CGPath(roundedRect: notchRect, cornerWidth: 44, cornerHeight: 44, transform: nil)
cg.setFillColor(NSColor.black.cgColor)
cg.addPath(notchPath)
cg.fillPath()

// Subtle Venn union circles behind symbol
let leftCircle = CGRect(x: 208, y: 292, width: 360, height: 360)
let rightCircle = CGRect(x: 456, y: 292, width: 360, height: 360)
cg.setFillColor(NSColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 0.24).cgColor)
cg.fillEllipse(in: leftCircle)
cg.setFillColor(NSColor(red: 0.38, green: 0.40, blue: 0.95, alpha: 0.28).cgColor)
cg.fillEllipse(in: rightCircle)

cg.setStrokeColor(NSColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 0.85).cgColor)
cg.setLineWidth(14)
cg.strokeEllipse(in: leftCircle)
cg.strokeEllipse(in: rightCircle)
cg.restoreGState()

// Outer subtle border
cg.addPath(bgPath)
cg.setStrokeColor(NSColor.white.withAlphaComponent(0.16).cgColor)
cg.setLineWidth(6)
cg.strokePath()

// Big crisp ∪ glyph
let paragraph = NSMutableParagraphStyle()
paragraph.alignment = .center
let attrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 380, weight: .bold),
    .foregroundColor: NSColor.white,
    .paragraphStyle: paragraph
]
let glyph = NSAttributedString(string: "∪", attributes: attrs)
glyph.draw(in: CGRect(x: 0, y: 235, width: 1024, height: 430))

NSGraphicsContext.restoreGraphicsState()

let pngData = rep.representation(using: .png, properties: [:])!
try pngData.write(to: URL(fileURLWithPath: outputPath))

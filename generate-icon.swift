#!/usr/bin/swift
// generate-icon.swift — Run with: swift generate-icon.swift
import AppKit

_ = NSApplication.shared  // Initialize AppKit

let outputDir = "AppSwitcher/Assets.xcassets/AppIcon.appiconset"
try? FileManager.default.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

// MARK: - Render one size

func renderPNG(pixels: Int) -> Data? {
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false,
        colorSpaceName: NSColorSpaceName.calibratedRGB,
        bitmapFormat: [],
        bytesPerRow: 0, bitsPerPixel: 0
    ) else { return nil }

    NSGraphicsContext.saveGraphicsState()
    guard let gc = NSGraphicsContext(bitmapImageRep: bitmap) else { return nil }
    NSGraphicsContext.current = gc
    gc.imageInterpolation = NSImageInterpolation.high

    let s = CGFloat(pixels)
    let rect = NSRect(x: 0, y: 0, width: s, height: s)

    // ── Rounded rect clip (macOS icon standard radius ≈ 22.5%) ──────────
    let radius = s * 0.225
    let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    path.addClip()

    // ── Gradient background (blue → purple, top-left → bottom-right) ────
    NSGradient(colors: [
        NSColor(srgbRed: 0.22, green: 0.51, blue: 1.00, alpha: 1),
        NSColor(srgbRed: 0.45, green: 0.22, blue: 0.95, alpha: 1)
    ])!.draw(in: rect, angle: 135)

    // ── Subtle inner shadow for depth ────────────────────────────────────
    let shadow = NSShadow()
    shadow.shadowColor = NSColor(white: 0, alpha: 0.25)
    shadow.shadowBlurRadius = s * 0.04
    shadow.shadowOffset = NSSize(width: 0, height: -s * 0.02)
    shadow.set()

    // ── White keyboard SF Symbol ─────────────────────────────────────────
    let ptSize = s * 0.50
    let symConfig = NSImage.SymbolConfiguration(pointSize: ptSize, weight: .medium)
        .applying(NSImage.SymbolConfiguration(paletteColors: [.white]))

    if let sym = NSImage(systemSymbolName: "keyboard.fill",
                         accessibilityDescription: nil)?
        .withSymbolConfiguration(symConfig) {
        let x = (s - sym.size.width)  / 2
        let y = (s - sym.size.height) / 2
        sym.draw(in: NSRect(x: x, y: y, width: sym.size.width, height: sym.size.height),
                 from: .zero, operation: .sourceOver, fraction: 0.95)
    }

    NSGraphicsContext.restoreGraphicsState()
    return bitmap.representation(using: NSBitmapImageRep.FileType.png, properties: [:])
}

// MARK: - Generate all required macOS icon sizes

let specs: [(pt: Int, scale: Int)] = [
    (16, 1), (16, 2),
    (32, 1), (32, 2),
    (128, 1), (128, 2),
    (256, 1), (256, 2),
    (512, 1), (512, 2),
]

var ok = true
for spec in specs {
    let px   = spec.pt * spec.scale
    let name = spec.scale == 2
        ? "icon_\(spec.pt)x\(spec.pt)@2x.png"
        : "icon_\(spec.pt)x\(spec.pt).png"

    if let data = renderPNG(pixels: px) {
        do {
            try data.write(to: URL(fileURLWithPath: "\(outputDir)/\(name)"))
            print("✓ \(name)  (\(px)×\(px) px)")
        } catch {
            print("✗ \(name): \(error.localizedDescription)")
            ok = false
        }
    } else {
        print("✗ \(name): render failed")
        ok = false
    }
}

print(ok ? "\n✅ All icons generated in \(outputDir)" : "\n⚠️  Some icons failed")

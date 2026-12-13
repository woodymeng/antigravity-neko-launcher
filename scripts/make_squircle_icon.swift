import AppKit

guard CommandLine.arguments.count == 3 else {
    fputs("Usage: swift make_squircle_icon.swift <input_image> <output.icns|output.ico>\n", stderr)
    exit(1)
}

let inputPath = CommandLine.arguments[1]
let outputPath = CommandLine.arguments[2]
let isICO = outputPath.lowercased().hasSuffix(".ico")

guard let srcImage = NSImage(contentsOfFile: inputPath) else {
    fputs("Failed to load image: \(inputPath)\n", stderr)
    exit(1)
}

func renderSquirclePNG(from image: NSImage, pixelSize: Int, insetRatio: CGFloat) -> Data? {
    let size = CGFloat(pixelSize)
    let inset = size * insetRatio
    let iconRect = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let cornerRadius = (size - inset * 2) * 0.225

    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else { return nil }

    rep.size = NSSize(width: size, height: size)

    NSGraphicsContext.saveGraphicsState()
    guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
    NSGraphicsContext.current = ctx
    ctx.imageInterpolation = .high

    let cg = ctx.cgContext
    cg.clear(CGRect(x: 0, y: 0, width: size, height: size))

    let squirclePath = NSBezierPath(roundedRect: iconRect, xRadius: cornerRadius, yRadius: cornerRadius)
    cg.saveGState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.32)
    shadow.shadowOffset = NSSize(width: 0, height: -size * 0.014)
    shadow.shadowBlurRadius = size * 0.024
    shadow.set()
    NSColor.black.setFill()
    squirclePath.fill()
    cg.restoreGState()

    cg.saveGState()
    squirclePath.addClip()
    image.draw(in: iconRect, from: .zero, operation: .sourceOver, fraction: 1.0)

    let strokeWidth = max(1.0, size * (4.0 / 1024.0))
    let strokePath = NSBezierPath(
        roundedRect: iconRect.insetBy(dx: strokeWidth / 2, dy: strokeWidth / 2),
        xRadius: max(1, cornerRadius - strokeWidth / 2),
        yRadius: max(1, cornerRadius - strokeWidth / 2)
    )
    NSColor.white.withAlphaComponent(0.24).setStroke()
    strokePath.lineWidth = strokeWidth
    strokePath.stroke()
    cg.restoreGState()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

func appendLE<T: FixedWidthInteger>(_ data: inout Data, _ value: T) {
    var v = value.littleEndian
    withUnsafeBytes(of: &v) { data.append(contentsOf: $0) }
}

if isICO {
    // Windows PNG-in-ICO (16, 32, 48, 64, 128, 256) with minimal margin for crisp taskbar look
    let sizes = [16, 32, 48, 64, 128, 256]
    var pngs: [(Int, Data)] = []
    for px in sizes {
        guard let d = renderSquirclePNG(from: srcImage, pixelSize: px, insetRatio: 0.04) else {
            fputs("Failed to render \(px)px ICO frame\n", stderr)
            exit(1)
        }
        pngs.append((px, d))
    }

    var ico = Data()
    appendLE(&ico, UInt16(0))                // Reserved
    appendLE(&ico, UInt16(1))                // Type: ICON
    appendLE(&ico, UInt16(pngs.count))       // Count

    var offset = UInt32(6 + 16 * pngs.count)
    for (px, d) in pngs {
        ico.append(px >= 256 ? 0 : UInt8(px))
        ico.append(px >= 256 ? 0 : UInt8(px))
        ico.append(0)                        // Palette count
        ico.append(0)                        // Reserved
        appendLE(&ico, UInt16(1))            // Color planes
        appendLE(&ico, UInt16(32))           // Bits per pixel
        appendLE(&ico, UInt32(d.count))      // Image size
        appendLE(&ico, offset)               // Image offset
        offset += UInt32(d.count)
    }
    for (_, d) in pngs {
        ico.append(d)
    }

    do {
        try ico.write(to: URL(fileURLWithPath: outputPath))
    } catch {
        fputs("Failed to write .ico: \(error)\n", stderr)
        exit(1)
    }
} else {
    // macOS Apple HIG squircle .icns
    let chunksSpec: [(String, Int)] = [
        ("icp4", 16),
        ("icp5", 32),
        ("icp6", 64),
        ("ic07", 128),
        ("ic08", 256),
        ("ic09", 512),
        ("ic10", 1024),
        ("ic11", 32),
        ("ic12", 64),
        ("ic13", 256),
        ("ic14", 512)
    ]

    var pngCache: [Int: Data] = [:]
    var body = Data()

    for (tag, px) in chunksSpec {
        let png: Data
        if let cached = pngCache[px] {
            png = cached
        } else {
            guard let rendered = renderSquirclePNG(from: srcImage, pixelSize: px, insetRatio: 100.0 / 1024.0) else {
                fputs("Failed to render \(px)px ICNS frame\n", stderr)
                exit(1)
            }
            pngCache[px] = rendered
            png = rendered
        }
        var lengthBE = UInt32(8 + png.count).bigEndian
        body.append(contentsOf: tag.utf8)
        withUnsafeBytes(of: &lengthBE) { body.append(contentsOf: $0) }
        body.append(png)
    }

    var icns = Data()
    icns.append(contentsOf: "icns".utf8)
    var totalLenBE = UInt32(8 + body.count).bigEndian
    withUnsafeBytes(of: &totalLenBE) { icns.append(contentsOf: $0) }
    icns.append(body)

    do {
        try icns.write(to: URL(fileURLWithPath: outputPath))
    } catch {
        fputs("Failed to write .icns: \(error)\n", stderr)
        exit(1)
    }
}

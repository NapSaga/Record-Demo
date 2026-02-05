import SwiftUI
import AppKit

struct ClipPalette {
    let base: Color
    let dark: Color
    let light: Color
    let overlay: Color
    let studioTint: Color
}

enum ColorAnalyzer {
    static func palette(from image: NSImage) -> ClipPalette {
        guard let baseColor = dominantColor(from: image) else {
            return ClipPalette(
                base: Color.hex(0x64748B),
                dark: Color.hex(0x0B0F1E),
                light: Color.hex(0xE2E8F0),
                overlay: Color.hex(0x94A3B8, alpha: 0.18),
                studioTint: Color.hex(0xCBD5F5, alpha: 0.42)
            )
        }
        let dark = baseColor.adjusted(saturation: 1.15, brightness: 0.55)
        let light = baseColor.adjusted(saturation: 0.85, brightness: 1.18)
        let overlay = baseColor.adjusted(saturation: 0.65, brightness: 1.1).withAlpha(0.18)
        let studio = baseColor.adjusted(saturation: 0.75, brightness: 1.22).withAlpha(0.42)
        return ClipPalette(
            base: Color(nsColor: baseColor),
            dark: Color(nsColor: dark),
            light: Color(nsColor: light),
            overlay: Color(nsColor: overlay),
            studioTint: Color(nsColor: studio)
        )
    }

    private static func dominantColor(from image: NSImage) -> NSColor? {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return nil
        }
        let targetSize = CGSize(width: 48, height: 48)
        let width = Int(targetSize.width)
        let height = Int(targetSize.height)
        let bytesPerRow = width * 4
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }
        context.interpolationQuality = .medium
        context.draw(cgImage, in: CGRect(origin: .zero, size: targetSize))
        guard let data = context.data else { return nil }
        let buffer = data.bindMemory(to: UInt8.self, capacity: width * height * 4)

        var totalR: Double = 0
        var totalG: Double = 0
        var totalB: Double = 0
        var totalCount: Double = 0

        for pixel in stride(from: 0, to: width * height * 4, by: 4) {
            let alpha = Double(buffer[pixel + 3]) / 255.0
            if alpha < 0.05 { continue }
            let r = min(Double(buffer[pixel]) / 255.0 / alpha, 1.0)
            let g = min(Double(buffer[pixel + 1]) / 255.0 / alpha, 1.0)
            let b = min(Double(buffer[pixel + 2]) / 255.0 / alpha, 1.0)
            totalR += r
            totalG += g
            totalB += b
            totalCount += 1.0
        }

        guard totalCount > 0 else { return nil }
        let avgR = totalR / totalCount
        let avgG = totalG / totalCount
        let avgB = totalB / totalCount
        return NSColor(srgbRed: avgR, green: avgG, blue: avgB, alpha: 1.0)
    }
}

private extension NSColor {
    func adjusted(saturation: CGFloat, brightness: CGFloat) -> NSColor {
        let color = usingColorSpace(.sRGB) ?? self
        var hue: CGFloat = 0
        var sat: CGFloat = 0
        var bri: CGFloat = 0
        var alpha: CGFloat = 0
        color.getHue(&hue, saturation: &sat, brightness: &bri, alpha: &alpha)
        let newSat = min(max(sat * saturation, 0), 1)
        let newBri = min(max(bri * brightness, 0), 1)
        return NSColor(hue: hue, saturation: newSat, brightness: newBri, alpha: alpha)
    }

    func withAlpha(_ alpha: CGFloat) -> NSColor {
        let color = usingColorSpace(.sRGB) ?? self
        return NSColor(srgbRed: color.redComponent, green: color.greenComponent, blue: color.blueComponent, alpha: alpha)
    }
}

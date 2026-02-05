import SwiftUI
import AppKit

struct ClipMetrics {
    let averageLuminance: Double
    let contrast: Double
    let edgeDensity: Double
    let pixelSize: CGSize

    var aspectRatio: Double {
        let height = max(pixelSize.height, 1)
        return Double(pixelSize.width / height)
    }
}

enum ClipAnalyzer {
    static func metrics(from image: NSImage) -> ClipMetrics {
        let pixelSize = image.pixelSize
        let fallback = ClipMetrics(averageLuminance: 0.5, contrast: 0.0, edgeDensity: 0.0, pixelSize: pixelSize)
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return fallback
        }
        let targetSize = CGSize(width: 64, height: 64)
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
            return fallback
        }
        context.interpolationQuality = .medium
        context.draw(cgImage, in: CGRect(origin: .zero, size: targetSize))
        guard let data = context.data else {
            return fallback
        }
        let buffer = data.bindMemory(to: UInt8.self, capacity: width * height * 4)

        var sum: Double = 0
        var sumSq: Double = 0
        var totalCount: Double = 0
        var luma = Array(repeating: 0.0, count: width * height)

        for pixel in stride(from: 0, to: width * height * 4, by: 4) {
            let alpha = Double(buffer[pixel + 3]) / 255.0
            let index = pixel / 4
            if alpha < 0.05 {
                luma[index] = 0
                continue
            }
            let r = min(Double(buffer[pixel]) / 255.0 / alpha, 1.0)
            let g = min(Double(buffer[pixel + 1]) / 255.0 / alpha, 1.0)
            let b = min(Double(buffer[pixel + 2]) / 255.0 / alpha, 1.0)
            let luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b
            sum += luminance
            sumSq += luminance * luminance
            totalCount += 1.0
            luma[index] = luminance
        }

        guard totalCount > 0 else {
            return fallback
        }
        let average = sum / totalCount
        let variance = max(sumSq / totalCount - average * average, 0.0)
        let contrast = sqrt(variance)

        var edgeCount = 0
        var edgeTotal = 0
        let edgeThreshold = 0.18
        if width > 2 && height > 2 {
            for y in 1..<(height - 1) {
                let row = y * width
                let rowAbove = (y - 1) * width
                let rowBelow = (y + 1) * width
                for x in 1..<(width - 1) {
                    let tl = luma[rowAbove + x - 1]
                    let tc = luma[rowAbove + x]
                    let tr = luma[rowAbove + x + 1]
                    let ml = luma[row + x - 1]
                    let mr = luma[row + x + 1]
                    let bl = luma[rowBelow + x - 1]
                    let bc = luma[rowBelow + x]
                    let br = luma[rowBelow + x + 1]

                    let gx = (-1.0 * tl) + (1.0 * tr) + (-2.0 * ml) + (2.0 * mr) + (-1.0 * bl) + (1.0 * br)
                    let gy = (-1.0 * tl) + (-2.0 * tc) + (-1.0 * tr) + (1.0 * bl) + (2.0 * bc) + (1.0 * br)
                    let magnitude = min(sqrt(gx * gx + gy * gy) / 4.0, 1.0)
                    if magnitude > edgeThreshold {
                        edgeCount += 1
                    }
                    edgeTotal += 1
                }
            }
        }
        let edgeDensity = edgeTotal > 0 ? Double(edgeCount) / Double(edgeTotal) : 0.0
        return ClipMetrics(averageLuminance: average, contrast: contrast, edgeDensity: edgeDensity, pixelSize: pixelSize)
    }
}

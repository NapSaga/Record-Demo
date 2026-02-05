import SwiftUI
import AppKit
import Foundation

enum NoiseTexture {
    static let tile: NSImage = NoiseTexture.makeNoiseImage(size: 128, seed: 0xC0FFEE)

    private static func makeNoiseImage(size: Int, seed: UInt64) -> NSImage {
        let width = size
        let height = size
        let count = width * height * 4
        var data = [UInt8](repeating: 0, count: count)
        var generator = SeededGenerator(seed: seed)

        for idx in stride(from: 0, to: count, by: 4) {
            let value = UInt8(truncatingIfNeeded: generator.next() >> 32)
            data[idx] = value
            data[idx + 1] = value
            data[idx + 2] = value
            data[idx + 3] = 255
        }

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bytesPerRow = width * 4
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        let cfData = Data(data) as CFData
        guard let provider = CGDataProvider(data: cfData) else {
            return NSImage(size: NSSize(width: width, height: height))
        }
        guard let cgImage = CGImage(
            width: width,
            height: height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGBitmapInfo(rawValue: bitmapInfo),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        ) else {
            return NSImage(size: NSSize(width: width, height: height))
        }
        return NSImage(cgImage: cgImage, size: NSSize(width: width, height: height))
    }
}

private struct SeededGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed
    }

    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1
        return state
    }
}

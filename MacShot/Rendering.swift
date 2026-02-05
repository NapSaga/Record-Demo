import SwiftUI
import AppKit

struct CanvasSettings {
    let imageSize: CGSize
    let padding: CGFloat
    let cornerRadius: CGFloat
    let clipMode: ClipMode
    let lighting: LightingStyle
    let backgroundStyle: BackgroundStyle
    let texture: TextureStyle
    let solidColor: Color
    let gradientStart: Color
    let gradientEnd: Color
    let blurTint: Color
    let blurRadius: CGFloat
    let palette: ClipPalette

    var canvasSize: CGSize {
        CGSize(width: imageSize.width + padding * 2, height: imageSize.height + padding * 2)
    }
}

func scaleToFit(contentSize: CGSize, targetSize: CGSize) -> CGFloat {
    guard contentSize.width > 0, contentSize.height > 0, targetSize.width > 0, targetSize.height > 0 else {
        return 1.0
    }
    let scale = min(targetSize.width / contentSize.width, targetSize.height / contentSize.height)
    return min(1.0, scale)
}

@MainActor
func renderPNGData(image: NSImage, settings: CanvasSettings, targetCanvasSize: CGSize, scale: CGFloat) -> Data? {
    let view = ExportCanvasView(image: image, settings: settings, targetSize: targetCanvasSize)
        .frame(width: targetCanvasSize.width, height: targetCanvasSize.height)
    let renderer = ImageRenderer(content: view)
    renderer.scale = scale
    renderer.proposedSize = ProposedViewSize(width: targetCanvasSize.width, height: targetCanvasSize.height)

    guard let cgImage = renderer.cgImage else {
        return nil
    }
    let rep = NSBitmapImageRep(cgImage: cgImage)
    return rep.representation(using: NSBitmapImageRep.FileType.png, properties: [:])
}

@MainActor
func renderContactSheetPNGData(
    images: [NSImage],
    layout: ContactSheetLayout,
    settingsProvider: @escaping (NSImage) -> CanvasSettings,
    targetCanvasSize: CGSize,
    scale: CGFloat
) -> Data? {
    let view = ExportContactSheetView(images: images, layout: layout, settingsProvider: settingsProvider, targetSize: targetCanvasSize)
        .frame(width: targetCanvasSize.width, height: targetCanvasSize.height)
    let renderer = ImageRenderer(content: view)
    renderer.scale = scale
    renderer.proposedSize = ProposedViewSize(width: targetCanvasSize.width, height: targetCanvasSize.height)

    guard let cgImage = renderer.cgImage else {
        return nil
    }
    let rep = NSBitmapImageRep(cgImage: cgImage)
    return rep.representation(using: NSBitmapImageRep.FileType.png, properties: [:])
}

extension NSImage {
    var pixelSize: CGSize {
        if let cgImage = cgImage(forProposedRect: nil, context: nil, hints: nil) {
            return CGSize(width: cgImage.width, height: cgImage.height)
        }
        let candidates = representations.filter { $0.pixelsWide > 0 && $0.pixelsHigh > 0 }
        if let rep = candidates.max(by: { $0.pixelsWide < $1.pixelsWide }) {
            return CGSize(width: rep.pixelsWide, height: rep.pixelsHigh)
        }
        return size
    }
}

extension Color {
    static func hex(_ value: UInt32, alpha: Double = 1.0) -> Color {
        let red = Double((value >> 16) & 0xFF) / 255.0
        let green = Double((value >> 8) & 0xFF) / 255.0
        let blue = Double(value & 0xFF) / 255.0
        return Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}

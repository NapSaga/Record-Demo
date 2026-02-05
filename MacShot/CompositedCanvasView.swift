import SwiftUI
import AppKit

struct CompositedCanvasView: View {
    let image: NSImage
    let settings: CanvasSettings

    var body: some View {
        let canvasSize = settings.canvasSize
        ZStack {
            CanvasBackgroundView(image: image, settings: settings, canvasSize: canvasSize)
            CanvasForegroundView(image: image, settings: settings, canvasSize: canvasSize)
            CanvasVignetteView(settings: settings, canvasSize: canvasSize)
        }
        .frame(width: canvasSize.width, height: canvasSize.height)
        .clipped()
    }
}

struct ExportCanvasView: View {
    let image: NSImage
    let settings: CanvasSettings
    let targetSize: CGSize

    var body: some View {
        let contentSize = settings.canvasSize
        let scale = scaleToFit(contentSize: contentSize, targetSize: targetSize)
        ZStack {
            CanvasBackgroundView(image: image, settings: settings, canvasSize: targetSize)
            CanvasForegroundView(image: image, settings: settings, canvasSize: contentSize)
                .frame(width: contentSize.width, height: contentSize.height)
                .clipped()
                .scaleEffect(scale, anchor: .center)
            CanvasVignetteView(settings: settings, canvasSize: targetSize)
        }
        .frame(width: targetSize.width, height: targetSize.height)
        .clipped()
    }
}

private struct CanvasBackgroundView: View {
    let image: NSImage
    let settings: CanvasSettings
    let canvasSize: CGSize

    var body: some View {
        ZStack {
            backgroundLayer
            grainLayer
        }
        .frame(width: canvasSize.width, height: canvasSize.height)
        .clipped()
    }

    @ViewBuilder
    private var backgroundLayer: some View {
        switch settings.backgroundStyle {
        case .adaptiveGradient:
            LinearGradient(
                colors: [settings.palette.dark, settings.palette.light],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .studioLight:
            StudioLightBackground(
                palette: settings.palette,
                base: settings.solidColor,
                size: canvasSize
            )
        case .glassBlur:
            GlassBlurBackground(
                image: image,
                settings: settings,
                canvasSize: canvasSize
            )
        case .paper:
            PaperBackground(base: settings.solidColor)
        }
    }

    private var grainLayer: some View {
        Group {
            if settings.texture.contains(.grain) {
                Image(nsImage: NoiseTexture.tile)
                    .resizable(resizingMode: .tile)
                    .frame(width: canvasSize.width, height: canvasSize.height)
                    .opacity(0.08)
                    .blendMode(.softLight)
            }
        }
    }
}

private struct CanvasVignetteView: View {
    let settings: CanvasSettings
    let canvasSize: CGSize

    var body: some View {
        Group {
            if settings.texture.contains(.vignette) {
                RadialGradient(
                    colors: [Color.clear, Color.black.opacity(0.24)],
                    center: .center,
                    startRadius: min(canvasSize.width, canvasSize.height) * 0.2,
                    endRadius: max(canvasSize.width, canvasSize.height) * 0.7
                )
                .frame(width: canvasSize.width, height: canvasSize.height)
            }
        }
        .allowsHitTesting(false)
    }
}

private struct CanvasForegroundView: View {
    let image: NSImage
    let settings: CanvasSettings
    let canvasSize: CGSize

    var body: some View {
        let layout = imageLayout(for: settings, canvasSize: canvasSize)
        let rounded = RoundedRectangle(cornerRadius: settings.cornerRadius, style: .continuous)
        let strokeOpacity: Double = settings.clipMode == .fullBleed ? 0.0 : 0.08
        return Image(nsImage: image)
            .resizable()
            .aspectRatio(contentMode: layout.contentMode)
            .frame(width: layout.size.width, height: layout.size.height)
            .clipShape(rounded)
            .shadow(color: Color.black.opacity(settings.lighting.shadowOpacity), radius: settings.lighting.shadowRadius, x: 0, y: settings.lighting.shadowOffsetY)
            .overlay(rounded.strokeBorder(Color.white.opacity(strokeOpacity), lineWidth: 1))
            .overlay(
                LinearGradient(
                    colors: [Color.white.opacity(settings.lighting.highlightOpacity), Color.white.opacity(0.0)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .clipShape(rounded)
                .blendMode(.screen)
            )
            .padding(layout.padding)
    }

    private struct ImageLayout {
        let size: CGSize
        let padding: CGFloat
        let contentMode: ContentMode
    }

    private func imageLayout(for settings: CanvasSettings, canvasSize: CGSize) -> ImageLayout {
        switch settings.clipMode {
        case .free:
            return ImageLayout(size: settings.imageSize, padding: settings.padding, contentMode: .fit)
        case .centered:
            let scale: CGFloat = 0.96
            return ImageLayout(
                size: CGSize(width: settings.imageSize.width * scale, height: settings.imageSize.height * scale),
                padding: settings.padding,
                contentMode: .fit
            )
        case .floating:
            let scale: CGFloat = 0.9
            return ImageLayout(
                size: CGSize(width: settings.imageSize.width * scale, height: settings.imageSize.height * scale),
                padding: settings.padding + 12,
                contentMode: .fit
            )
        case .fullBleed:
            return ImageLayout(size: canvasSize, padding: 0, contentMode: .fill)
        }
    }
}

private struct GlassBlurBackground: View {
    let image: NSImage
    let settings: CanvasSettings
    let canvasSize: CGSize

    var body: some View {
        Image(nsImage: image)
            .resizable()
            .scaledToFill()
            .frame(width: canvasSize.width, height: canvasSize.height)
            .scaleEffect(1.05)
            .blur(radius: settings.blurRadius + 10)
            .clipped()
            .overlay(settings.blurTint)
            .overlay(
                LinearGradient(
                    colors: [settings.palette.overlay, settings.palette.overlay.opacity(0.5)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(Color.white.opacity(0.04))
    }
}

private struct StudioLightBackground: View {
    let palette: ClipPalette
    let base: Color
    let size: CGSize

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [base, base.opacity(0.96)],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [palette.studioTint, Color.clear],
                center: .topLeading,
                startRadius: size.width * 0.06,
                endRadius: max(size.width, size.height) * 0.85
            )
            RadialGradient(
                colors: [Color.white.opacity(0.35), Color.clear],
                center: .topTrailing,
                startRadius: size.width * 0.04,
                endRadius: max(size.width, size.height) * 0.6
            )
            LinearGradient(
                colors: [Color.black.opacity(0.12), Color.clear],
                startPoint: .bottom,
                endPoint: .center
            )
        }
    }
}

private struct PaperBackground: View {
    let base: Color

    var body: some View {
        LinearGradient(
            colors: [base, base.opacity(0.96)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

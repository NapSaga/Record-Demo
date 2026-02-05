import SwiftUI
import AppKit

struct ContactSheetLayout {
    let columns: Int
    let rows: Int
    let cellSize: CGSize
    let spacing: CGFloat
    let padding: CGFloat
    let size: CGSize
    let background: Color
}

struct ContactSheetView: View {
    let images: [NSImage]
    let layout: ContactSheetLayout
    let settingsProvider: (NSImage) -> CanvasSettings

    var body: some View {
        ZStack {
            layout.background
            ContactSheetGridView(images: images, layout: layout, settingsProvider: settingsProvider)
        }
        .frame(width: layout.size.width, height: layout.size.height)
        .clipped()
    }
}

struct ExportContactSheetView: View {
    let images: [NSImage]
    let layout: ContactSheetLayout
    let settingsProvider: (NSImage) -> CanvasSettings
    let targetSize: CGSize

    var body: some View {
        let scale = scaleToFit(contentSize: layout.size, targetSize: targetSize)
        ZStack {
            layout.background
            ContactSheetGridView(images: images, layout: layout, settingsProvider: settingsProvider)
                .frame(width: layout.size.width, height: layout.size.height)
                .scaleEffect(scale, anchor: .center)
        }
        .frame(width: targetSize.width, height: targetSize.height)
        .clipped()
    }
}

private struct ContactSheetGridView: View {
    let images: [NSImage]
    let layout: ContactSheetLayout
    let settingsProvider: (NSImage) -> CanvasSettings

    var body: some View {
        let grid = Array(repeating: GridItem(.fixed(layout.cellSize.width), spacing: layout.spacing), count: layout.columns)
        LazyVGrid(columns: grid, spacing: layout.spacing) {
            ForEach(Array(images.enumerated()), id: \.offset) { _, image in
                let settings = settingsProvider(image)
                CompositedCanvasView(image: image, settings: settings)
                    .frame(width: settings.canvasSize.width, height: settings.canvasSize.height)
                    .frame(width: layout.cellSize.width, height: layout.cellSize.height)
            }
        }
        .padding(layout.padding)
    }
}

import SwiftUI
import AppKit
import UniformTypeIdentifiers
import Foundation

enum ExportScale: Int, CaseIterable, Identifiable {
    case x1 = 1
    case x2 = 2
    case x3 = 3

    var id: Int { rawValue }
    var label: String { "\(rawValue)x" }
}

enum ExportCanvasPreset: String, CaseIterable, Identifiable {
    case auto = "Auto"
    case x = "X"
    case linkedIn = "LinkedIn"
    case instagramPortrait = "Instagram Portrait"
    case story = "Story"

    var id: String { rawValue }

    var size: CGSize? {
        switch self {
        case .auto:
            return nil
        case .x:
            return CGSize(width: 1200, height: 675)
        case .linkedIn:
            return CGSize(width: 1200, height: 627)
        case .instagramPortrait:
            return CGSize(width: 1080, height: 1350)
        case .story:
            return CGSize(width: 1080, height: 1920)
        }
    }

    var label: String {
        switch self {
        case .auto:
            return "Auto (fit al contenuto)"
        default:
            if let size {
                return "\(rawValue) (\(Int(size.width)) × \(Int(size.height)) px)"
            }
            return rawValue
        }
    }
}

enum OutputMode: String, CaseIterable, Identifiable {
    case single = "Single"
    case contactSheet = "Contact Sheet"

    var id: String { rawValue }
}

enum ContactSheetColumns: String, CaseIterable, Identifiable {
    case auto = "Auto"
    case two = "2"
    case three = "3"

    var id: String { rawValue }

    var label: String { rawValue }

    func resolvedColumns(for count: Int) -> Int {
        switch self {
        case .auto:
            if count <= 1 { return 1 }
            return count <= 4 ? 2 : 3
        case .two:
            return 2
        case .three:
            return 3
        }
    }
}

enum ClipboardWriteStrategy: String, CaseIterable, Identifiable {
    case both = "Write (Both)"
    case pngOnly = "Write (PNG only)"
    case nsImageOnly = "Write (NSImage only)"

    var id: String { rawValue }
}

@MainActor
final class MacShotViewModel: ObservableObject {
    @Published var inputImage: NSImage? {
        didSet {
            updatePaletteCache()
            updateAnalysisCache()
        }
    }

    @Published var outputMode: OutputMode = .single {
        didSet {
            syncImagesForMode()
            updateAnalysisCache()
        }
    }

    @Published var contactSheetColumns: ContactSheetColumns = .auto
    @Published var inputImages: [NSImage] = [] {
        didSet {
            updateAnalysisCache()
        }
    }

    @Published var padding: CGFloat = 72
    @Published var cornerRadius: CGFloat = 18
    @Published var shadowRadius: CGFloat = 28
    @Published var shadowOpacity: Double = 0.35
    @Published var shadowOffsetY: CGFloat = 16
    @Published var highlightOpacity: Double = 0.08

    @Published var clipMode: ClipMode = .centered
    @Published var backgroundStyle: BackgroundStyle = .adaptiveGradient
    @Published var textureStyle: TextureStyle = .none
    @Published var exportScale: ExportScale = .x2
    @Published var exportCanvasPreset: ExportCanvasPreset = .auto

    @Published var solidColor: Color = .hex(0xF6F7FB)
    @Published var gradientStart: Color = .hex(0xE7ECF5)
    @Published var gradientEnd: Color = .hex(0xF7F9FD)
    @Published var blurTint: Color = .hex(0xF2F4FF, alpha: 0.18)

    @Published var selectedIntent: PresetIntent = .ui
    @Published var selectedMood: PresetMood = .minimal
    @Published var selectedPresetName: String = "UI / Minimal"
    @Published var selectedCanonicalStyleID: String? = CanonicalStyles.defaultStyle.id
    @Published var isCustomMode: Bool = false
    @Published var showAlert = false
    @Published var alertMessage = ""
    @Published var showToast = false
    @Published var toastMessage = ""
    @Published var lastPasteboardType: String = "—"
    @Published var lastCopyPixelSize: CGSize?
    @Published var lastPNGByteSize: Int?
    @Published private(set) var analysisMetrics: ClipMetrics?

    let blurRadius: CGFloat = 34
    private var toastTask: Task<Void, Never>?
    // Default clipboard strategy: .both (PNG + NSImage)
    private let defaultClipboardStrategy: ClipboardWriteStrategy = .both
    private var cachedPalette: ClipPalette?
    private var cachedImageID: ObjectIdentifier?
    private var cachedMetrics: ClipMetrics?
    private var cachedMetricsImageID: ObjectIdentifier?

    init() {
        applyCanonicalStyle(CanonicalStyles.defaultStyle)
    }

    var hasImages: Bool {
        switch outputMode {
        case .single:
            return inputImage != nil
        case .contactSheet:
            return !inputImages.isEmpty
        }
    }

    private func syncImagesForMode() {
        switch outputMode {
        case .single:
            if inputImage == nil, let first = inputImages.first {
                inputImage = first
            }
        case .contactSheet:
            if inputImages.isEmpty, let image = inputImage {
                inputImages = [image]
            }
        }
    }

    func settings(for image: NSImage) -> CanvasSettings {
        let pixelSize = image.pixelSize
        let safeSize = pixelSize.width > 0 && pixelSize.height > 0 ? pixelSize : CGSize(width: 960, height: 600)
        let palette = palette(for: image)
        return CanvasSettings(
            imageSize: safeSize,
            padding: padding,
            cornerRadius: cornerRadius,
            clipMode: clipMode,
            lighting: LightingStyle(
                shadowRadius: shadowRadius,
                shadowOpacity: shadowOpacity,
                shadowOffsetY: shadowOffsetY,
                highlightOpacity: highlightOpacity
            ),
            backgroundStyle: backgroundStyle,
            texture: textureStyle,
            solidColor: solidColor,
            gradientStart: gradientStart,
            gradientEnd: gradientEnd,
            blurTint: blurTint,
            blurRadius: blurRadius,
            palette: palette
        )
    }

    private func updatePaletteCache() {
        guard let image = inputImage else {
            cachedPalette = nil
            cachedImageID = nil
            return
        }
        cachedImageID = ObjectIdentifier(image)
        cachedPalette = ColorAnalyzer.palette(from: image)
    }

    private func palette(for image: NSImage) -> ClipPalette {
        let token = ObjectIdentifier(image)
        if let cachedPalette, cachedImageID == token {
            return cachedPalette
        }
        let palette = ColorAnalyzer.palette(from: image)
        cachedPalette = palette
        cachedImageID = token
        return palette
    }

    private func updateAnalysisCache() {
        guard let image = primaryImageForAnalysis() else {
            cachedMetrics = nil
            cachedMetricsImageID = nil
            analysisMetrics = nil
            return
        }
        _ = metrics(for: image)
    }

    private func metrics(for image: NSImage) -> ClipMetrics {
        let token = ObjectIdentifier(image)
        if let cachedMetrics, cachedMetricsImageID == token {
            analysisMetrics = cachedMetrics
            return cachedMetrics
        }
        let metrics = ClipAnalyzer.metrics(from: image)
        cachedMetrics = metrics
        cachedMetricsImageID = token
        analysisMetrics = metrics
        return metrics
    }

    func outputPixelSize(for image: NSImage) -> CGSize {
        let settings = settings(for: image)
        let scale = CGFloat(exportScale.rawValue)
        let canvasSize = exportCanvasSize(for: settings.canvasSize)
        return CGSize(width: canvasSize.width * scale, height: canvasSize.height * scale)
    }

    func outputPixelSizeForCurrent() -> CGSize? {
        switch outputMode {
        case .single:
            guard let image = inputImage else { return nil }
            return outputPixelSize(for: image)
        case .contactSheet:
            guard !inputImages.isEmpty else { return nil }
            let layout = contactSheetLayout(for: inputImages)
            let scale = CGFloat(exportScale.rawValue)
            let canvasSize = exportCanvasSize(for: layout.size)
            return CGSize(width: canvasSize.width * scale, height: canvasSize.height * scale)
        }
    }

    func exportCanvasSize(for contentSize: CGSize) -> CGSize {
        if let size = exportCanvasPreset.size {
            return size
        }
        return contentSize
    }

    func contactSheetLayout(for images: [NSImage]) -> ContactSheetLayout {
        let columns = contactSheetColumns.resolvedColumns(for: images.count)
        let spacing = contactSheetSpacing()
        let padding = spacing

        let sizes = images.map { settings(for: $0).canvasSize }
        let maxWidth = sizes.map(\.width).max() ?? 0
        let maxHeight = sizes.map(\.height).max() ?? 0
        let cellSize = CGSize(width: maxWidth, height: maxHeight)

        let rows = columns > 0 ? Int(ceil(Double(images.count) / Double(columns))) : 1
        let gridWidth = CGFloat(columns) * cellSize.width + CGFloat(max(columns - 1, 0)) * spacing
        let gridHeight = CGFloat(rows) * cellSize.height + CGFloat(max(rows - 1, 0)) * spacing
        let size = CGSize(width: gridWidth + padding * 2, height: gridHeight + padding * 2)

        return ContactSheetLayout(
            columns: columns,
            rows: rows,
            cellSize: cellSize,
            spacing: spacing,
            padding: padding,
            size: size,
            background: contactSheetBackground()
        )
    }

    private func contactSheetSpacing() -> CGFloat {
        let raw = padding * 0.35
        return min(max(raw, 24), 64)
    }

    private func contactSheetBackground() -> Color {
        solidColor
    }

    func applyPreset(intent: PresetIntent, mood: PresetMood) {
        let preset = StyleLibrary.preset(intent: intent, mood: mood)
        preset.apply(to: self)
    }

    func applyCanonicalStyle(_ style: CanonicalStyle) {
        style.apply(to: self)
    }

    func makeItBeautiful() {
        guard let image = primaryImageForAnalysis() else {
            presentAlert("Import an image before styling.")
            return
        }
        let style = pickMagicStyle(for: image)
        applyCanonicalStyle(style)
        showToast("Styled")
    }

    func activateCustomMode() {
        if !isCustomMode {
            isCustomMode = true
        }
    }

    private func primaryImageForAnalysis() -> NSImage? {
        switch outputMode {
        case .single:
            return inputImage
        case .contactSheet:
            return inputImages.first
        }
    }

    private func pickMagicStyle(for image: NSImage) -> CanonicalStyle {
        let metrics = metrics(for: image)
        let avg = metrics.averageLuminance
        let contrast = metrics.contrast
        let aspect = metrics.aspectRatio
        let edges = metrics.edgeDensity

        struct Thresholds {
            static let veryWideAspect = 1.9
            static let wideAspect = 1.6
            static let highEdgeDensity = 0.10
            static let lowEdgeDensity = 0.05
            static let darkLuminance = 0.33
            static let brightLuminance = 0.76
            static let highContrast = 0.22
            static let lowContrast = 0.16
        }

        if aspect >= Thresholds.veryWideAspect {
            return canonicalStyle(id: "dashboard-glass")
        }
        if edges >= Thresholds.highEdgeDensity {
            if aspect >= Thresholds.wideAspect || contrast >= Thresholds.highContrast {
                return canonicalStyle(id: "dashboard-glass")
            }
            return canonicalStyle(id: "code-premium-dark")
        }

        if avg < Thresholds.darkLuminance {
            return canonicalStyle(id: "code-premium-dark")
        }
        if avg > Thresholds.brightLuminance && edges <= Thresholds.lowEdgeDensity {
            return canonicalStyle(id: "ui-minimal")
        }
        if aspect >= Thresholds.wideAspect && contrast >= Thresholds.highContrast {
            return canonicalStyle(id: "dashboard-glass")
        }
        if contrast < Thresholds.lowContrast && edges <= Thresholds.lowEdgeDensity {
            return canonicalStyle(id: "editorial-paper")
        }
        return canonicalStyle(id: "minimal-studio-light")
    }

    private func canonicalStyle(id: String) -> CanonicalStyle {
        CanonicalStyles.all.first { $0.id == id } ?? CanonicalStyles.defaultStyle
    }

    func applyStyle(values: StyleValues, label: String, intent: PresetIntent?, mood: PresetMood?, canonicalID: String?) {
        padding = values.padding
        cornerRadius = values.cornerRadius
        shadowRadius = values.lighting.shadowRadius
        shadowOpacity = values.lighting.shadowOpacity
        shadowOffsetY = values.lighting.shadowOffsetY
        highlightOpacity = values.lighting.highlightOpacity
        clipMode = values.clipMode
        backgroundStyle = values.backgroundStyle
        textureStyle = values.texture
        solidColor = values.solidColor
        gradientStart = values.gradientStart
        gradientEnd = values.gradientEnd
        blurTint = values.blurTint
        if let intent {
            selectedIntent = intent
        }
        if let mood {
            selectedMood = mood
        }
        selectedPresetName = label
        selectedCanonicalStyleID = canonicalID
        isCustomMode = false
    }

    func reset() {
        applyCanonicalStyle(CanonicalStyles.defaultStyle)
    }

    func importImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = outputMode == .contactSheet

        if panel.runModal() == .OK {
            if outputMode == .contactSheet {
                loadImages(from: panel.urls)
            } else if let url = panel.url {
                loadImage(from: url)
            }
        }
    }

    func loadImage(from url: URL) {
        guard let image = NSImage(contentsOf: url) else {
            presentAlert("Unable to load image from the selected file.")
            return
        }
        inputImage = image
    }

    func loadImages(from urls: [URL]) {
        let images = urls.compactMap { NSImage(contentsOf: $0) }
        guard !images.isEmpty else {
            presentAlert("Unable to load images from the selected files.")
            return
        }
        inputImages = images
    }

    func loadSampleSet() {
        let images = SampleSetProvider.loadSampleImages(count: 6)
        guard !images.isEmpty else {
            presentAlert("Unable to load sample images.")
            return
        }
        inputImages = images
        outputMode = .contactSheet
        contactSheetColumns = .auto
        showToast("Sample set loaded")
    }

    func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        if outputMode == .contactSheet {
            let fileProviders = providers.filter { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }
            if !fileProviders.isEmpty {
                var urls: [URL] = []
                let group = DispatchGroup()
                let lock = NSLock()
                for provider in fileProviders {
                    group.enter()
                    provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                        let url: URL?
                        if let directURL = item as? URL {
                            url = directURL
                        } else if let data = item as? Data {
                            url = URL(dataRepresentation: data, relativeTo: nil)
                        } else {
                            url = nil
                        }
                        if let resolvedURL = url {
                            lock.lock()
                            urls.append(resolvedURL)
                            lock.unlock()
                        }
                        group.leave()
                    }
                }
                group.notify(queue: .main) {
                    self.loadImages(from: urls)
                }
                return true
            }

            let imageProviders = providers.filter { $0.canLoadObject(ofClass: NSImage.self) }
            if !imageProviders.isEmpty {
                var images: [NSImage] = []
                let group = DispatchGroup()
                let lock = NSLock()
                for provider in imageProviders {
                    group.enter()
                    _ = provider.loadObject(ofClass: NSImage.self) { object, _ in
                        if let image = object as? NSImage {
                            lock.lock()
                            images.append(image)
                            lock.unlock()
                        }
                        group.leave()
                    }
                }
                group.notify(queue: .main) {
                    if images.isEmpty {
                        self.presentAlert("Unable to load images from the drop.")
                    } else {
                        self.inputImages = images
                    }
                }
                return true
            }
        }

        if let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }) {
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                let url: URL?
                if let directURL = item as? URL {
                    url = directURL
                } else if let data = item as? Data {
                    url = URL(dataRepresentation: data, relativeTo: nil)
                } else {
                    url = nil
                }
                guard let resolvedURL = url else { return }
                Task { @MainActor in
                    self.loadImage(from: resolvedURL)
                }
            }
            return true
        }

        if let provider = providers.first(where: { $0.canLoadObject(ofClass: NSImage.self) }) {
            _ = provider.loadObject(ofClass: NSImage.self) { object, _ in
                guard let image = object as? NSImage else { return }
                Task { @MainActor in
                    self.inputImage = image
                }
            }
            return true
        }

        return false
    }

    func moveImage(from source: Int, to destination: Int) {
        guard source != destination else { return }
        guard source >= 0, source < inputImages.count else { return }
        guard destination >= 0, destination < inputImages.count else { return }
        let movingImage = inputImages.remove(at: source)
        let adjustedDestination = destination > source ? destination - 1 : destination
        inputImages.insert(movingImage, at: adjustedDestination)
    }

    func moveImageLeft(at index: Int) {
        guard index > 0, index < inputImages.count else { return }
        inputImages.swapAt(index, index - 1)
    }

    func moveImageRight(at index: Int) {
        guard index >= 0, index < inputImages.count - 1 else { return }
        inputImages.swapAt(index, index + 1)
    }

    func removeImage(at index: Int) {
        guard index >= 0, index < inputImages.count else { return }
        inputImages.remove(at: index)
    }

    func pasteFromClipboard() {
        let pasteboard = NSPasteboard.general
        if let data = pasteboard.data(forType: .png), let image = NSImage(data: data) {
            if outputMode == .contactSheet {
                inputImages = [image]
            } else {
                inputImage = image
            }
            return
        }
        if let data = pasteboard.data(forType: .tiff), let image = NSImage(data: data) {
            if outputMode == .contactSheet {
                inputImages = [image]
            } else {
                inputImage = image
            }
            return
        }
        if let fileURLString = pasteboard.string(forType: .fileURL), let url = URL(string: fileURLString) {
            if outputMode == .contactSheet {
                loadImages(from: [url])
            } else {
                loadImage(from: url)
            }
            return
        }
        presentAlert("Clipboard does not contain an image.")
    }

    func copyToClipboard() {
        copyToClipboard(strategy: defaultClipboardStrategy)
    }

    func copyToClipboardPNGOnly() {
        copyToClipboard(strategy: .pngOnly)
    }

    func copyToClipboardImageOnly() {
        copyToClipboard(strategy: .nsImageOnly)
    }

    private func copyToClipboard(strategy: ClipboardWriteStrategy) {
        if outputMode == .contactSheet {
            copyContactSheetToClipboard()
            return
        }
        guard let image = inputImage else {
            presentAlert("Import an image before copying to the clipboard.")
            return
        }
        let settings = settings(for: image)
        let targetSize = exportCanvasSize(for: settings.canvasSize)
        let data = renderPNGData(image: image, settings: settings, targetCanvasSize: targetSize, scale: CGFloat(exportScale.rawValue))
        let pasteboard = NSPasteboard.general
        let item = NSPasteboardItem()
        pasteboard.clearContents()
        var success = false

        switch strategy {
        case .pngOnly:
            if let data {
                success = pasteboard.setData(data, forType: .png)
            }
        case .nsImageOnly:
            success = pasteboard.writeObjects([image])
        case .both:
            if let data {
                item.setData(data, forType: .png)
            }
            if let tiff = image.tiffRepresentation {
                item.setData(tiff, forType: .tiff)
            }
            success = pasteboard.writeObjects([item])
            if !success, let data {
                success = pasteboard.setData(data, forType: .png)
            }
        }

        let types = pasteboard.types?.map { $0.rawValue } ?? []
        lastPasteboardType = types.isEmpty ? "—" : types.joined(separator: ", ")
        lastCopyPixelSize = targetSize
        lastPNGByteSize = data?.count

        if success || !types.isEmpty {
            showToast("Copied")
        } else {
            presentAlert("Failed to write to the clipboard.")
        }
    }

    private func copyContactSheetToClipboard() {
        guard !inputImages.isEmpty else {
            presentAlert("Import images before copying to the clipboard.")
            return
        }
        let layout = contactSheetLayout(for: inputImages)
        let targetSize = exportCanvasSize(for: layout.size)
        let scale = CGFloat(exportScale.rawValue)
        guard let data = renderContactSheetPNGData(images: inputImages, layout: layout, settingsProvider: { self.settings(for: $0) }, targetCanvasSize: targetSize, scale: scale) else {
            presentAlert("Unable to render contact sheet for the clipboard.")
            return
        }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        let success = pasteboard.setData(data, forType: .png)

        let types = pasteboard.types?.map { $0.rawValue } ?? []
        lastPasteboardType = types.isEmpty ? "—" : types.joined(separator: ", ")
        lastCopyPixelSize = targetSize
        lastPNGByteSize = data.count

        if success || !types.isEmpty {
            showToast("Copied")
        } else {
            presentAlert("Failed to write to the clipboard.")
        }
    }

    func exportPNG() {
        if outputMode == .contactSheet {
            exportContactSheet()
            return
        }
        guard let image = inputImage else {
            presentAlert("Import an image before exporting.")
            return
        }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "MacShot.png"
        if panel.runModal() == .OK, let url = panel.url {
            let settings = settings(for: image)
            let targetSize = exportCanvasSize(for: settings.canvasSize)
            guard let data = renderPNGData(image: image, settings: settings, targetCanvasSize: targetSize, scale: CGFloat(exportScale.rawValue)) else {
                presentAlert("Unable to render PNG for export.")
                return
            }
            do {
                try data.write(to: url)
                showToast("Exported")
            } catch {
                presentAlert("Failed to write PNG: \(error.localizedDescription)")
            }
        }
    }

    private func exportContactSheet() {
        guard !inputImages.isEmpty else {
            presentAlert("Import images before exporting.")
            return
        }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = "MacShot-ContactSheet.png"
        if panel.runModal() == .OK, let url = panel.url {
            let layout = contactSheetLayout(for: inputImages)
            let targetSize = exportCanvasSize(for: layout.size)
            let scale = CGFloat(exportScale.rawValue)
            guard let data = renderContactSheetPNGData(images: inputImages, layout: layout, settingsProvider: { self.settings(for: $0) }, targetCanvasSize: targetSize, scale: scale) else {
                presentAlert("Unable to render contact sheet for export.")
                return
            }
            do {
                try data.write(to: url)
                try exportContactSheetSingles(to: url.deletingLastPathComponent(), baseName: url.deletingPathExtension().lastPathComponent)
                showToast("Exported")
            } catch {
                presentAlert("Failed to export contact sheet: \(error.localizedDescription)")
            }
        }
    }

    private func exportContactSheetSingles(to directory: URL, baseName: String) throws {
        let tempDirectory = FileManager.default.temporaryDirectory.appendingPathComponent("MacShotSingles-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: tempDirectory)
        }

        for (index, image) in inputImages.enumerated() {
            let settings = settings(for: image)
            let targetSize = exportCanvasSize(for: settings.canvasSize)
            guard let data = renderPNGData(image: image, settings: settings, targetCanvasSize: targetSize, scale: CGFloat(exportScale.rawValue)) else {
                throw NSError(domain: "MacShot", code: 2, userInfo: [NSLocalizedDescriptionKey: "Unable to render PNG for one of the images."])
            }
            let fileURL = tempDirectory.appendingPathComponent(String(format: "%@-%02d.png", baseName, index + 1))
            try data.write(to: fileURL)
        }

        let zipName = "\(baseName)-Singles.zip"
        let zipURL = directory.appendingPathComponent(zipName)
        if FileManager.default.fileExists(atPath: zipURL.path) {
            try FileManager.default.removeItem(at: zipURL)
        }
        try createZipArchive(from: tempDirectory, to: zipURL, keepParent: false)
    }

    private func createZipArchive(from sourceURL: URL, to destinationURL: URL, keepParent: Bool) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        var arguments = ["-c", "-k"]
        if keepParent {
            arguments.append("--keepParent")
        }
        arguments.append(sourceURL.path)
        arguments.append(destinationURL.path)
        process.arguments = arguments

        let errorPipe = Pipe()
        process.standardError = errorPipe

        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            let data = errorPipe.fileHandleForReading.readDataToEndOfFile()
            let message = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            throw NSError(
                domain: "MacShot",
                code: 3,
                userInfo: [NSLocalizedDescriptionKey: message?.isEmpty == false ? message! : "Unable to create zip archive."]
            )
        }
    }

    private func showToast(_ message: String) {
        toastTask?.cancel()
        toastMessage = message
        withAnimation(.easeInOut(duration: 0.2)) {
            showToast = true
        }
        toastTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                showToast = false
            }
        }
    }

    private func presentAlert(_ message: String) {
        alertMessage = message
        showAlert = true
    }
}

private enum SampleSetProvider {
    private static let palette: [(NSColor, NSColor)] = [
        (NSColor(calibratedRed: 0.10, green: 0.16, blue: 0.32, alpha: 1.0), NSColor(calibratedRed: 0.16, green: 0.24, blue: 0.48, alpha: 1.0)),
        (NSColor(calibratedRed: 0.12, green: 0.50, blue: 0.54, alpha: 1.0), NSColor(calibratedRed: 0.38, green: 0.78, blue: 0.84, alpha: 1.0)),
        (NSColor(calibratedRed: 0.84, green: 0.36, blue: 0.24, alpha: 1.0), NSColor(calibratedRed: 0.98, green: 0.62, blue: 0.40, alpha: 1.0)),
        (NSColor(calibratedRed: 0.42, green: 0.30, blue: 0.78, alpha: 1.0), NSColor(calibratedRed: 0.66, green: 0.58, blue: 0.92, alpha: 1.0)),
        (NSColor(calibratedRed: 0.12, green: 0.64, blue: 0.36, alpha: 1.0), NSColor(calibratedRed: 0.45, green: 0.86, blue: 0.56, alpha: 1.0)),
        (NSColor(calibratedRed: 0.20, green: 0.20, blue: 0.20, alpha: 1.0), NSColor(calibratedRed: 0.38, green: 0.38, blue: 0.38, alpha: 1.0))
    ]

    static func loadSampleImages(count: Int) -> [NSImage] {
        let names = (1...count).map { "Sample-\($0)" }
        var results: [NSImage] = []
        for (index, name) in names.enumerated() {
            if let image = loadFromBundle(name: name) {
                results.append(image)
            } else {
                let colors = palette[index % palette.count]
                results.append(makePlaceholder(index: index + 1, size: CGSize(width: 1400, height: 900), colors: colors))
            }
        }
        return results
    }

    private static func loadFromBundle(name: String) -> NSImage? {
        if let image = NSImage(named: name) {
            return image
        }
        let extensions = ["png", "jpg", "jpeg", "heic"]
        for ext in extensions {
            if let url = Bundle.main.url(forResource: name, withExtension: ext),
               let image = NSImage(contentsOf: url) {
                return image
            }
        }
        return nil
    }

    private static func makePlaceholder(index: Int, size: CGSize, colors: (NSColor, NSColor)) -> NSImage {
        let image = NSImage(size: size)
        image.lockFocus()
        let rect = CGRect(origin: .zero, size: size)
        if let gradient = NSGradient(colors: [colors.0, colors.1]) {
            gradient.draw(in: rect, angle: 35)
        } else {
            colors.0.setFill()
            NSBezierPath(rect: rect).fill()
        }

        let label = "Sample \(index)"
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 72, weight: .semibold),
            .foregroundColor: NSColor.white.withAlphaComponent(0.85),
            .paragraphStyle: paragraph
        ]
        let textRect = CGRect(x: 0, y: size.height * 0.5 - 48, width: size.width, height: 96)
        label.draw(in: textRect, withAttributes: attributes)
        image.unlockFocus()
        return image
    }
}

extension Notification.Name {
    static let loadSampleSet = Notification.Name("MacShot.LoadSampleSet")
}

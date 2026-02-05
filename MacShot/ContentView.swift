import SwiftUI
import UniformTypeIdentifiers
import Foundation
import AppKit

struct ContentView: View {
    @StateObject private var model = MacShotViewModel()
    @State private var isDropping = false
    @State private var isDemoMode = false
    @Environment(\.colorScheme) private var colorScheme

    private let panelWidth: CGFloat = 320
    private var theme: UITheme { UITheme(colorScheme) }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            HStack(spacing: 0) {
                previewArea
                Divider()
                controlPanel
            }
            .background(theme.windowBackground)
            .onPasteCommand(of: [UTType.fileURL, UTType.image, UTType.png, UTType.tiff]) { providers in
                if !model.handleDrop(providers) {
                    model.pasteFromClipboard()
                }
            }
            .focusable()
            overlayControls
        }
        .onReceive(NotificationCenter.default.publisher(for: .loadSampleSet)) { _ in
            model.loadSampleSet()
        }
        .alert("MacShot", isPresented: $model.showAlert, actions: {
            Button("OK", role: .cancel) {}
        }, message: {
            Text(model.alertMessage)
        })
    }

    private var previewArea: some View {
        ZStack {
            LinearGradient(
                colors: [theme.previewStart, theme.previewEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            if model.outputMode == .contactSheet {
                if !model.inputImages.isEmpty {
                    GeometryReader { proxy in
                        let layout = model.contactSheetLayout(for: model.inputImages)
                        let targetSize = model.exportCanvasSize(for: layout.size)
                        let scale = min(1.0, min(proxy.size.width / targetSize.width, proxy.size.height / targetSize.height))

                        ExportContactSheetView(images: model.inputImages, layout: layout, settingsProvider: { model.settings(for: $0) }, targetSize: targetSize)
                            .scaleEffect(scale, anchor: .center)
                            .frame(width: proxy.size.width, height: proxy.size.height)
                    }
                    .padding(32)
                } else {
                    placeholderView
                }
            } else if let image = model.inputImage {
                GeometryReader { proxy in
                    let settings = model.settings(for: image)
                    let targetSize = model.exportCanvasSize(for: settings.canvasSize)
                    let scale = min(1.0, min(proxy.size.width / targetSize.width, proxy.size.height / targetSize.height))

                    ExportCanvasView(image: image, settings: settings, targetSize: targetSize)
                        .scaleEffect(scale, anchor: .center)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                }
                .padding(32)
            } else {
                placeholderView
            }
        }
        .onDrop(of: [UTType.fileURL.identifier, UTType.image.identifier], isTargeted: $isDropping) { providers in
            model.handleDrop(providers)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(isDropping ? Color.hex(0x2563EB) : Color.clear, lineWidth: 2)
                .padding(24)
        )
        .overlay(alignment: .topLeading) {
            recordDemoOverlay
        }
    }

    private var placeholderView: some View {
        VStack(spacing: 14) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 40))
                .foregroundStyle(theme.placeholderIcon)
            Text(model.outputMode == .contactSheet ? "Drop images to begin" : "Drop an image to begin")
                .font(.custom("Avenir Next Demi Bold", size: 16))
            Text("or")
                .foregroundStyle(theme.textSecondary)
            Button(action: { model.importImage() }) {
                Text(model.outputMode == .contactSheet ? "Import Images" : "Import Image")
                    .font(.custom("Avenir Next Demi Bold", size: 14))
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(theme.primaryButtonBackground))
                    .foregroundStyle(theme.primaryButtonText)
            }
            .buttonStyle(.plain)
        }
        .padding(44)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(theme.placeholderStroke, style: StrokeStyle(lineWidth: 1, dash: [6, 6]))
                .background(RoundedRectangle(cornerRadius: 18).fill(theme.placeholderFill))
        )
        .padding(32)
    }

    private var controlPanel: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(theme.panelBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(theme.panelStroke, lineWidth: 1)
                )

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if !isDemoMode {
                        headerBlock
                    }
                    magicBlock
                    if !isDemoMode {
                        modeBlock
                        if model.outputMode == .contactSheet {
                            contactSheetOrderBlock
                        }
                    }
                    canonicalStylesBlock
                    if !isDemoMode {
                        advancedBlock
                        exportBlock
                        actionBlock
#if DEBUG
                        demoToolsBlock
#endif
#if DEBUG
                        magicDebugBlock
#endif
#if DEBUG
                        clipboardDebugBlock
#endif
                    }
                }
                .padding(20)
            }
        }
        .frame(width: panelWidth)
        .padding(16)
    }

    private var headerBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("MacShot")
                .font(.custom("Avenir Next Demi Bold", size: 20))
            Text("Studio-grade exports in seconds")
                .font(.system(size: 12))
                .foregroundStyle(theme.textSecondary)

            Button(action: { model.importImage() }) {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.arrow.down")
                    Text(model.outputMode == .contactSheet ? "Import Images" : "Import Image")
                }
                .font(.custom("Avenir Next Demi Bold", size: 12))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(theme.controlSurface)
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var magicBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: { model.makeItBeautiful() }) {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                    Text("Make it beautiful")
                }
                .font(.custom("Avenir Next Demi Bold", size: 13))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 14).fill(theme.primaryButtonBackground))
                .foregroundStyle(theme.primaryButtonText)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.return, modifiers: [.command])
            .disabled(!model.hasImages)
        }
    }

    private var modeBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Mode")
            Picker("Output Mode", selection: $model.outputMode) {
                ForEach(OutputMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            if model.outputMode == .contactSheet {
                sectionTitle("Columns")
                Picker("Columns", selection: $model.contactSheetColumns) {
                    ForEach(ContactSheetColumns.allCases) { columns in
                        Text(columns.label).tag(columns)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    private var contactSheetOrderBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Contact Sheet")
            if model.inputImages.isEmpty {
                Text("Import images to reorder.")
                    .font(.system(size: 11))
                    .foregroundStyle(theme.textSecondary)
            } else {
                Text("Drag thumbnails to reorder.")
                    .font(.system(size: 11))
                    .foregroundStyle(theme.textSecondary)
                ContactSheetOrderView(model: model)
            }
        }
    }

    private var canonicalStylesBlock: some View {
        let columns = [GridItem(.flexible()), GridItem(.flexible())]
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionTitle("Styles")
                Spacer()
                if model.isCustomMode {
                    CustomBadge()
                }
            }

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(CanonicalStyles.all) { style in
                    CanonicalStyleCard(
                        style: style,
                        isSelected: model.selectedCanonicalStyleID == style.id,
                        showCustomBadge: model.isCustomMode && model.selectedCanonicalStyleID == style.id
                    ) {
                        model.applyCanonicalStyle(style)
                    }
                }
            }

            if !model.selectedPresetName.isEmpty {
                Text(model.selectedPresetName)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var advancedBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("Advanced")
            advancedPresetBlock
            sliderBlock
            shadowBlock
            backgroundBlock
        }
    }

    private var advancedPresetBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Intent")
            HStack(spacing: 8) {
                ForEach(PresetIntent.allCases) { intent in
                    PresetButton(title: intent.rawValue, isSelected: model.selectedIntent == intent) {
                        model.applyPreset(intent: intent, mood: model.selectedMood)
                    }
                }
            }
            sectionTitle("Mood")
            HStack(spacing: 8) {
                ForEach(PresetMood.allCases) { mood in
                    PresetButton(title: mood.rawValue, isSelected: model.selectedMood == mood) {
                        model.applyPreset(intent: model.selectedIntent, mood: mood)
                    }
                }
            }
        }
    }

    private var sliderBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("Layout")
            Picker("Clip Mode", selection: $model.clipMode) {
                ForEach(ClipMode.allCases) { mode in
                    Text(mode.shortLabel).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            sliderRow(title: "Padding", value: Binding(
                get: { Double(model.padding) },
                set: {
                    model.padding = CGFloat($0)
                    model.activateCustomMode()
                }
            ), range: 0...120, valueText: "\(Int(model.padding))")

            sliderRow(title: "Corner Radius", value: Binding(
                get: { Double(model.cornerRadius) },
                set: {
                    model.cornerRadius = CGFloat($0)
                    model.activateCustomMode()
                }
            ), range: 0...40, valueText: "\(Int(model.cornerRadius))")
        }
    }

    private var shadowBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle("Shadow")
            sliderRow(title: "Radius", value: Binding(
                get: { Double(model.shadowRadius) },
                set: {
                    model.shadowRadius = CGFloat($0)
                    model.activateCustomMode()
                }
            ), range: 0...40, valueText: "\(Int(model.shadowRadius))")

            sliderRow(title: "Opacity", value: Binding(
                get: { model.shadowOpacity },
                set: {
                    model.shadowOpacity = $0
                    model.activateCustomMode()
                }
            ), range: 0...1, valueText: String(format: "%.2f", model.shadowOpacity))

            sliderRow(title: "Highlight", value: Binding(
                get: { model.highlightOpacity },
                set: {
                    model.highlightOpacity = $0
                    model.activateCustomMode()
                }
            ), range: 0...0.4, valueText: String(format: "%.2f", model.highlightOpacity))

            sliderRow(title: "Offset Y", value: Binding(
                get: { Double(model.shadowOffsetY) },
                set: {
                    model.shadowOffsetY = CGFloat($0)
                    model.activateCustomMode()
                }
            ), range: 0...30, valueText: "\(Int(model.shadowOffsetY))")
        }
    }

    private var backgroundBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Background")
            Picker("Background", selection: $model.backgroundStyle) {
                ForEach(BackgroundStyle.allCases) { style in
                    Text(style.shortLabel).tag(style)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var exportBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Canvas Size")
            Picker("Canvas Size", selection: $model.exportCanvasPreset) {
                ForEach(ExportCanvasPreset.allCases) { preset in
                    Text(preset.label).tag(preset)
                }
            }
            .pickerStyle(.menu)

            sectionTitle("Export Scale")
            Picker("Scale", selection: $model.exportScale) {
                ForEach(ExportScale.allCases) { scale in
                    Text(scale.label).tag(scale)
                }
            }
            .pickerStyle(.segmented)

            Group {
                if let size = model.outputPixelSizeForCurrent() {
                    Text("Output: \(Int(size.width)) × \(Int(size.height)) px")
                } else {
                    Text("Output: —")
                }
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
        }
    }

    private var actionBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Actions")
            Button(action: { model.copyToClipboard() }) {
                Text("Copy to Clipboard")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 12).fill(theme.primaryButtonBackground))
                    .foregroundStyle(theme.primaryButtonText)
            }
            .buttonStyle(.plain)
            .disabled(!model.hasImages)

            Button(action: { model.exportPNG() }) {
                Text("Export PNG")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 12).fill(theme.secondaryButtonBackground))
                    .foregroundStyle(theme.secondaryButtonText)
            }
            .buttonStyle(.plain)
            .disabled(!model.hasImages)

            Button(action: { model.reset() }) {
                Text("Reset")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 12).stroke(theme.outlineBorder, lineWidth: 1))
                    .foregroundStyle(theme.secondaryButtonText)
            }
            .buttonStyle(.plain)
        }
    }

#if DEBUG
    private var magicDebugBlock: some View {
        let metrics = model.analysisMetrics
        return VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Debug")
            HStack {
                Text("Brightness")
                    .font(.system(size: 11, weight: .semibold))
                Spacer()
                Text(metrics.map { String(format: "%.3f", $0.averageLuminance) } ?? "—")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
            HStack {
                Text("Contrast")
                    .font(.system(size: 11, weight: .semibold))
                Spacer()
                Text(metrics.map { String(format: "%.3f", $0.contrast) } ?? "—")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
            HStack {
                Text("Edges")
                    .font(.system(size: 11, weight: .semibold))
                Spacer()
                Text(metrics.map { String(format: "%.3f", $0.edgeDensity) } ?? "—")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
            HStack {
                Text("Ratio")
                    .font(.system(size: 11, weight: .semibold))
                Spacer()
                Text(metrics.map { String(format: "%.2f", $0.aspectRatio) } ?? "—")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var clipboardDebugBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Clipboard Debug")
            HStack {
                Text("Types")
                    .font(.system(size: 11, weight: .semibold))
                Spacer()
                Text(model.lastPasteboardType)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)
            }
            HStack {
                Text("Output px")
                    .font(.system(size: 11, weight: .semibold))
                Spacer()
                if let size = model.lastCopyPixelSize {
                    Text("\(Int(size.width)) × \(Int(size.height))")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                } else {
                    Text("—")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
            HStack {
                Text("PNG bytes")
                    .font(.system(size: 11, weight: .semibold))
                Spacer()
                if let bytes = model.lastPNGByteSize {
                    Text("\(bytes)")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                } else {
                    Text("—")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 8) {
                Button(action: { model.copyToClipboardPNGOnly() }) {
                    Text("Write (PNG only)")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.08)))
                }
                .buttonStyle(.plain)
                .disabled(!model.hasImages)

                Button(action: { model.copyToClipboardImageOnly() }) {
                    Text("Write (NSImage only)")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.08)))
                }
                .buttonStyle(.plain)
                .disabled(!model.hasImages)
            }
        }
    }
#endif

    private var toastView: some View {
        Group {
            if model.showToast {
                Text(model.toastMessage)
                    .font(.system(size: 12, weight: .semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(theme.toastBackground, in: Capsule())
                    .overlay(Capsule().stroke(theme.toastStroke, lineWidth: 1))
                    .foregroundStyle(theme.toastText)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.showToast)
    }

    private var overlayControls: some View {
        VStack(alignment: .trailing, spacing: 10) {
#if DEBUG
            demoToggle
#endif
            toastView
        }
        .padding(.top, 16)
        .padding(.trailing, 20)
    }

    private var demoToggle: some View {
        HStack(spacing: 8) {
            Text("Record Demo")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(theme.textSecondary)
            Toggle("", isOn: $isDemoMode)
                .labelsHidden()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12).fill(theme.panelBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 12).stroke(theme.panelStroke, lineWidth: 1)
        )
    }

    private var recordDemoOverlay: some View {
#if DEBUG
        Group {
            if isDemoMode {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Record Demo")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(theme.textSecondary)
                    ForEach(Array(demoSteps.enumerated()), id: \.offset) { index, step in
                        HStack(spacing: 8) {
                            Text("\(index + 1)")
                                .font(.system(size: 9, weight: .semibold))
                                .frame(width: 18, height: 18)
                                .background(Circle().fill(theme.primaryButtonBackground))
                                .foregroundStyle(theme.primaryButtonText)
                            Text(step)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(theme.secondaryButtonText)
                        }
                    }
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(theme.panelBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 12).stroke(theme.panelStroke, lineWidth: 1)
                )
                .padding(16)
                .allowsHitTesting(false)
            }
        }
#else
        EmptyView()
#endif
    }

#if DEBUG
    private var demoToolsBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Demo Tools")
            Button(action: { model.loadSampleSet() }) {
                Text("Load Sample Set")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 12).fill(theme.secondaryButtonBackground))
                    .foregroundStyle(theme.secondaryButtonText)
            }
            .buttonStyle(.plain)
        }
    }
#endif

    private var demoSteps: [String] {
        [
            "Drop image",
            "Make it beautiful (⌘↩︎)",
            "Copy / Export",
            "Contact Sheet"
        ]
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.custom("Avenir Next Demi Bold", size: 11))
            .foregroundStyle(theme.sectionTitle)
            .tracking(1.2)
    }

    private func sliderRow(title: String, value: Binding<Double>, range: ClosedRange<Double>, valueText: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                Spacer()
                Text(valueText)
                    .font(.system(size: 11))
                    .foregroundStyle(theme.textSecondary)
            }
            Slider(value: value, in: range)
        }
    }
}

private struct ContactSheetOrderView: View {
    @ObservedObject var model: MacShotViewModel
    @State private var draggingImage: NSImage?
    @Environment(\.colorScheme) private var colorScheme
    private var theme: UITheme { UITheme(colorScheme) }

    var body: some View {
        let columns = [GridItem(.adaptive(minimum: 120), spacing: 10)]
        let items = model.inputImages.map { ContactSheetOrderItem(id: ObjectIdentifier($0), image: $0) }

        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(items) { item in
                let index = model.inputImages.firstIndex(where: { $0 === item.image }) ?? 0
                ContactSheetOrderTile(
                    image: item.image,
                    index: index,
                    count: model.inputImages.count,
                    moveLeft: { model.moveImageLeft(at: index) },
                    moveRight: { model.moveImageRight(at: index) },
                    remove: { model.removeImage(at: index) }
                )
                .onDrag {
                    draggingImage = item.image
                    return NSItemProvider(object: NSString(string: String(describing: item.id)))
                }
                .onDrop(
                    of: [UTType.text],
                    delegate: ContactSheetDropDelegate(
                        target: item.image,
                        imagesProvider: { model.inputImages },
                        moveAction: { source, destination in
                            model.moveImage(from: source, to: destination)
                        },
                        draggingImage: $draggingImage
                    )
                )
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(theme.controlSurface)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(theme.panelStroke, lineWidth: 1)
                )
        )
    }
}

private struct ContactSheetOrderItem: Identifiable {
    let id: ObjectIdentifier
    let image: NSImage
}

private struct ContactSheetOrderTile: View {
    let image: NSImage
    let index: Int
    let count: Int
    let moveLeft: () -> Void
    let moveRight: () -> Void
    let remove: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    private var theme: UITheme { UITheme(colorScheme) }

    var body: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(theme.windowBackground.opacity(0.6))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(theme.panelStroke, lineWidth: 1)
                    )

                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
                    .padding(8)

                Text("\(index + 1)")
                    .font(.system(size: 10, weight: .semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule().fill(theme.panelBackground)
                    )
                    .overlay(
                        Capsule().stroke(theme.panelStroke, lineWidth: 1)
                    )
                    .padding(6)
            }
            .frame(height: 76)

            HStack(spacing: 6) {
                ContactSheetTileButton(
                    systemName: "arrow.left",
                    label: "Move left",
                    isEnabled: index > 0,
                    action: moveLeft
                )
                ContactSheetTileButton(
                    systemName: "arrow.right",
                    label: "Move right",
                    isEnabled: index < count - 1,
                    action: moveRight
                )
                ContactSheetTileButton(
                    systemName: "trash",
                    label: "Remove",
                    isEnabled: true,
                    isDestructive: true,
                    action: remove
                )
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(theme.panelBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(theme.panelStroke, lineWidth: 1)
                )
        )
    }
}

private struct ContactSheetTileButton: View {
    let systemName: String
    let label: String
    let isEnabled: Bool
    var isDestructive: Bool = false
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    private var theme: UITheme { UITheme(colorScheme) }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 11, weight: .semibold))
                .frame(width: 26, height: 22)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(theme.controlSurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(theme.panelStroke, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .foregroundStyle(isDestructive ? Color.red : theme.secondaryButtonText)
        .disabled(!isEnabled)
        .help(label)
        .accessibilityLabel(Text(label))
    }
}

private struct ContactSheetDropDelegate: DropDelegate {
    let target: NSImage
    let imagesProvider: () -> [NSImage]
    let moveAction: (Int, Int) -> Void
    @Binding var draggingImage: NSImage?

    func dropEntered(info: DropInfo) {
        guard let draggingImage, draggingImage !== target else { return }
        let images = imagesProvider()
        guard let fromIndex = images.firstIndex(where: { $0 === draggingImage }),
              let toIndex = images.firstIndex(where: { $0 === target }) else { return }
        if fromIndex == toIndex { return }
        if fromIndex < toIndex, fromIndex == toIndex - 1 { return }
        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
            moveAction(fromIndex, toIndex)
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        draggingImage = nil
        return true
    }
}

private struct UITheme {
    let scheme: ColorScheme

    init(_ scheme: ColorScheme) {
        self.scheme = scheme
    }

    private var isDark: Bool { scheme == .dark }

    var windowBackground: Color {
        isDark ? Color.hex(0x0B0E14) : Color(.windowBackgroundColor)
    }

    var previewStart: Color {
        isDark ? Color.hex(0x0B0E14) : Color.hex(0xF2F4F8)
    }

    var previewEnd: Color {
        isDark ? Color.hex(0x111827) : Color.hex(0xE9ECF2)
    }

    var panelBackground: Color {
        isDark ? Color.hex(0x0F141C) : Color.white.opacity(0.72)
    }

    var panelStroke: Color {
        isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.08)
    }

    var controlSurface: Color {
        isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.08)
    }

    var primaryButtonBackground: Color {
        isDark ? Color.white.opacity(0.92) : Color.black.opacity(0.85)
    }

    var primaryButtonText: Color {
        isDark ? Color.black : Color.white
    }

    var secondaryButtonBackground: Color {
        isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)
    }

    var secondaryButtonText: Color {
        isDark ? Color.white : Color.primary
    }

    var outlineBorder: Color {
        isDark ? Color.white.opacity(0.18) : Color.black.opacity(0.18)
    }

    var textSecondary: Color {
        isDark ? Color.white.opacity(0.6) : Color.secondary
    }

    var sectionTitle: Color {
        isDark ? Color.white.opacity(0.6) : Color.black.opacity(0.55)
    }

    var placeholderStroke: Color {
        isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.12)
    }

    var placeholderFill: Color {
        isDark ? Color.white.opacity(0.04) : Color.white.opacity(0.6)
    }

    var placeholderIcon: Color {
        isDark ? Color.white.opacity(0.7) : Color.black.opacity(0.55)
    }

    var toastBackground: Color {
        isDark ? Color.hex(0x1A2230) : Color.black.opacity(0.85)
    }

    var toastStroke: Color {
        isDark ? Color.white.opacity(0.18) : Color.black.opacity(0.1)
    }

    var toastText: Color {
        isDark ? Color.white : Color.white
    }
}

private struct CustomBadge: View {
    @Environment(\.colorScheme) private var colorScheme
    private var theme: UITheme { UITheme(colorScheme) }

    var body: some View {
        Text("Custom")
            .font(.system(size: 9, weight: .semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule().fill(theme.primaryButtonBackground)
            )
            .foregroundStyle(theme.primaryButtonText)
    }
}

private struct CanonicalStyleCard: View {
    let style: CanonicalStyle
    let isSelected: Bool
    let showCustomBadge: Bool
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    private var theme: UITheme { UITheme(colorScheme) }

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [style.previewStart, style.previewEnd],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(isSelected ? style.previewAccent : theme.panelStroke, lineWidth: isSelected ? 2 : 1)
                    )

                VStack(alignment: .leading, spacing: 4) {
                    Text(style.title)
                        .font(.custom("Avenir Next Demi Bold", size: 12))
                        .foregroundStyle(style.textColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(style.subtitle)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(style.textColor.opacity(0.85))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)

                if showCustomBadge {
                    Text("Custom")
                        .font(.system(size: 8, weight: .semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(theme.primaryButtonBackground))
                        .foregroundStyle(theme.primaryButtonText)
                        .padding(8)
                }
            }
            .frame(height: 76)
        }
        .buttonStyle(.plain)
    }
}

private struct PresetButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    private var theme: UITheme { UITheme(colorScheme) }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.custom("Avenir Next Demi Bold", size: 11))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(
                    Capsule().fill(isSelected ? theme.primaryButtonBackground : theme.controlSurface)
                )
                .foregroundStyle(isSelected ? theme.primaryButtonText : theme.secondaryButtonText)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ContentView()
}

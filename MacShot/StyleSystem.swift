import SwiftUI

enum PresetIntent: String, CaseIterable, Identifiable {
    case code = "Code"
    case ui = "UI"
    case dashboard = "Dashboard"
    case mobile = "Mobile"

    var id: String { rawValue }
}

enum PresetMood: String, CaseIterable, Identifiable {
    case minimal = "Minimal"
    case premiumDark = "Premium Dark"
    case glass = "Glass"
    case editorial = "Editorial"

    var id: String { rawValue }
}

enum ClipMode: String, CaseIterable, Identifiable {
    case free = "Free"
    case centered = "Centered"
    case fullBleed = "Full Bleed"
    case floating = "Floating"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .free: return "Free"
        case .centered: return "Center"
        case .fullBleed: return "Bleed"
        case .floating: return "Float"
        }
    }
}

enum BackgroundStyle: String, CaseIterable, Identifiable {
    case adaptiveGradient = "Adaptive Gradient"
    case studioLight = "Studio Light"
    case glassBlur = "Glass Blur"
    case paper = "Paper"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .adaptiveGradient: return "Adaptive"
        case .studioLight: return "Studio"
        case .glassBlur: return "Glass"
        case .paper: return "Paper"
        }
    }
}

struct TextureStyle: OptionSet, Hashable {
    let rawValue: Int

    static let grain = TextureStyle(rawValue: 1 << 0)
    static let vignette = TextureStyle(rawValue: 1 << 1)
    static let none: TextureStyle = []
}

struct LightingStyle: Hashable {
    var shadowRadius: CGFloat
    var shadowOpacity: Double
    var shadowOffsetY: CGFloat
    var highlightOpacity: Double
}

struct StyleValues {
    let clipMode: ClipMode
    let backgroundStyle: BackgroundStyle
    let lighting: LightingStyle
    let texture: TextureStyle
    let padding: CGFloat
    let cornerRadius: CGFloat
    let solidColor: Color
    let gradientStart: Color
    let gradientEnd: Color
    let blurTint: Color
}

struct StylePreset: Identifiable {
    let intent: PresetIntent
    let mood: PresetMood
    let values: StyleValues

    var id: String { "\(intent.rawValue)-\(mood.rawValue)" }
    var name: String { "\(intent.rawValue) / \(mood.rawValue)" }

    @MainActor
    func apply(to viewModel: MacShotViewModel) {
        viewModel.applyStyle(
            values: values,
            label: name,
            intent: intent,
            mood: mood,
            canonicalID: nil
        )
    }
}

struct CanonicalStyle: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let values: StyleValues
    let previewStart: Color
    let previewEnd: Color
    let previewAccent: Color
    let textColor: Color
    let intentHint: PresetIntent?
    let moodHint: PresetMood?

    var displayName: String { "\(title) / \(subtitle)" }

    @MainActor
    func apply(to viewModel: MacShotViewModel) {
        viewModel.applyStyle(
            values: values,
            label: displayName,
            intent: intentHint,
            mood: moodHint,
            canonicalID: id
        )
    }
}

enum CanonicalStyles {
    static let all: [CanonicalStyle] = [
        CanonicalStyle(
            id: "code-premium-dark",
            title: "Code",
            subtitle: "Premium Dark",
            values: StyleValues(
                clipMode: .floating,
                backgroundStyle: .studioLight,
                lighting: LightingStyle(shadowRadius: 38, shadowOpacity: 0.45, shadowOffsetY: 24, highlightOpacity: 0.18),
                texture: .none,
                padding: 100,
                cornerRadius: 14,
                solidColor: Color.hex(0x0B0F1E),
                gradientStart: Color.hex(0x0B0F1E),
                gradientEnd: Color.hex(0x1B2547),
                blurTint: Color.hex(0x1A2033, alpha: 0.28)
            ),
            previewStart: Color.hex(0x0B0F1E),
            previewEnd: Color.hex(0x1B2547),
            previewAccent: Color.hex(0x5DD8FF),
            textColor: .white,
            intentHint: .code,
            moodHint: .premiumDark
        ),
        CanonicalStyle(
            id: "ui-minimal",
            title: "UI",
            subtitle: "Minimal",
            values: StyleValues(
                clipMode: .centered,
                backgroundStyle: .adaptiveGradient,
                lighting: LightingStyle(shadowRadius: 22, shadowOpacity: 0.22, shadowOffsetY: 12, highlightOpacity: 0.08),
                texture: .none,
                padding: 72,
                cornerRadius: 18,
                solidColor: Color.hex(0xF6F7FB),
                gradientStart: Color.hex(0xE7ECF5),
                gradientEnd: Color.hex(0xF7F9FD),
                blurTint: Color.hex(0xF2F4FF, alpha: 0.18)
            ),
            previewStart: Color.hex(0xEEF2F8),
            previewEnd: Color.hex(0xF8FAFF),
            previewAccent: Color.hex(0x94A3B8),
            textColor: .black,
            intentHint: .ui,
            moodHint: .minimal
        ),
        CanonicalStyle(
            id: "dashboard-glass",
            title: "Dashboard",
            subtitle: "Glass",
            values: StyleValues(
                clipMode: .fullBleed,
                backgroundStyle: .glassBlur,
                lighting: LightingStyle(shadowRadius: 26, shadowOpacity: 0.22, shadowOffsetY: 12, highlightOpacity: 0.12),
                texture: [.grain],
                padding: 22,
                cornerRadius: 12,
                solidColor: Color.hex(0xF4F7FB),
                gradientStart: Color.hex(0xE8EEF8),
                gradientEnd: Color.hex(0xDCE6F4),
                blurTint: Color.hex(0xE6F1FF, alpha: 0.20)
            ),
            previewStart: Color.hex(0xCBDDF2),
            previewEnd: Color.hex(0xEAF1FB),
            previewAccent: Color.hex(0x7DD3FC),
            textColor: .black,
            intentHint: .dashboard,
            moodHint: .glass
        ),
        CanonicalStyle(
            id: "editorial-paper",
            title: "Editorial",
            subtitle: "Paper",
            values: StyleValues(
                clipMode: .centered,
                backgroundStyle: .paper,
                lighting: LightingStyle(shadowRadius: 18, shadowOpacity: 0.18, shadowOffsetY: 10, highlightOpacity: 0.06),
                texture: [.grain, .vignette],
                padding: 86,
                cornerRadius: 10,
                solidColor: Color.hex(0xF6F1E9),
                gradientStart: Color.hex(0xF6F1E9),
                gradientEnd: Color.hex(0xEFE5D7),
                blurTint: Color.hex(0xE6DFD2, alpha: 0.16)
            ),
            previewStart: Color.hex(0xF3E9DB),
            previewEnd: Color.hex(0xEADBC7),
            previewAccent: Color.hex(0xC4A484),
            textColor: .black,
            intentHint: .ui,
            moodHint: .editorial
        ),
        CanonicalStyle(
            id: "glass-future",
            title: "Glass",
            subtitle: "Future",
            values: StyleValues(
                clipMode: .floating,
                backgroundStyle: .glassBlur,
                lighting: LightingStyle(shadowRadius: 32, shadowOpacity: 0.32, shadowOffsetY: 20, highlightOpacity: 0.20),
                texture: [.grain],
                padding: 90,
                cornerRadius: 22,
                solidColor: Color.hex(0x0B1320),
                gradientStart: Color.hex(0x0B1320),
                gradientEnd: Color.hex(0x102A43),
                blurTint: Color.hex(0xBEE8FF, alpha: 0.22)
            ),
            previewStart: Color.hex(0x0B1220),
            previewEnd: Color.hex(0x123147),
            previewAccent: Color.hex(0x5EEAD4),
            textColor: .white,
            intentHint: .ui,
            moodHint: .glass
        ),
        CanonicalStyle(
            id: "minimal-studio-light",
            title: "Minimal",
            subtitle: "Studio Light",
            values: StyleValues(
                clipMode: .centered,
                backgroundStyle: .studioLight,
                lighting: LightingStyle(shadowRadius: 24, shadowOpacity: 0.20, shadowOffsetY: 14, highlightOpacity: 0.10),
                texture: .none,
                padding: 78,
                cornerRadius: 16,
                solidColor: Color.hex(0xF4F6FB),
                gradientStart: Color.hex(0xF2F5FB),
                gradientEnd: Color.hex(0xE6ECF6),
                blurTint: Color.hex(0xE3ECFF, alpha: 0.16)
            ),
            previewStart: Color.hex(0xEEF2FA),
            previewEnd: Color.hex(0xE4EAF4),
            previewAccent: Color.hex(0xC7D2FE),
            textColor: .black,
            intentHint: .ui,
            moodHint: .minimal
        )
    ]

    static let defaultStyle: CanonicalStyle = {
        all.first { $0.id == "ui-minimal" } ?? all[0]
    }()
}

enum StyleLibrary {
    static func preset(intent: PresetIntent, mood: PresetMood) -> StylePreset {
        let intentStyle = intentDefaults(intent)
        let moodStyle = moodDefaults(mood)
        return StylePreset(
            intent: intent,
            mood: mood,
            values: StyleValues(
                clipMode: intentStyle.clipMode,
                backgroundStyle: moodStyle.backgroundStyle,
                lighting: moodStyle.lighting,
                texture: moodStyle.texture,
                padding: intentStyle.padding,
                cornerRadius: intentStyle.cornerRadius,
                solidColor: moodStyle.solidColor,
                gradientStart: moodStyle.gradientStart,
                gradientEnd: moodStyle.gradientEnd,
                blurTint: moodStyle.blurTint
            )
        )
    }

    private struct IntentDefaults {
        let clipMode: ClipMode
        let padding: CGFloat
        let cornerRadius: CGFloat
    }

    private struct MoodDefaults {
        let backgroundStyle: BackgroundStyle
        let lighting: LightingStyle
        let texture: TextureStyle
        let solidColor: Color
        let gradientStart: Color
        let gradientEnd: Color
        let blurTint: Color
    }

    private static func intentDefaults(_ intent: PresetIntent) -> IntentDefaults {
        switch intent {
        case .code:
            return IntentDefaults(clipMode: .floating, padding: 96, cornerRadius: 14)
        case .ui:
            return IntentDefaults(clipMode: .centered, padding: 72, cornerRadius: 18)
        case .dashboard:
            return IntentDefaults(clipMode: .fullBleed, padding: 28, cornerRadius: 12)
        case .mobile:
            return IntentDefaults(clipMode: .floating, padding: 90, cornerRadius: 28)
        }
    }

    private static func moodDefaults(_ mood: PresetMood) -> MoodDefaults {
        switch mood {
        case .minimal:
            return MoodDefaults(
                backgroundStyle: .adaptiveGradient,
                lighting: LightingStyle(shadowRadius: 24, shadowOpacity: 0.24, shadowOffsetY: 14, highlightOpacity: 0.08),
                texture: .none,
                solidColor: Color.hex(0xF6F7FB),
                gradientStart: Color.hex(0xE7ECF5),
                gradientEnd: Color.hex(0xF7F9FD),
                blurTint: Color.hex(0xF2F4FF, alpha: 0.18)
            )
        case .premiumDark:
            return MoodDefaults(
                backgroundStyle: .studioLight,
                lighting: LightingStyle(shadowRadius: 34, shadowOpacity: 0.42, shadowOffsetY: 20, highlightOpacity: 0.14),
                texture: .none,
                solidColor: Color.hex(0x0C101A),
                gradientStart: Color.hex(0x0B0F1E),
                gradientEnd: Color.hex(0x1B2547),
                blurTint: Color.hex(0x1A2033, alpha: 0.28)
            )
        case .glass:
            return MoodDefaults(
                backgroundStyle: .glassBlur,
                lighting: LightingStyle(shadowRadius: 30, shadowOpacity: 0.30, shadowOffsetY: 18, highlightOpacity: 0.16),
                texture: [.grain],
                solidColor: Color.hex(0xF6F7FB),
                gradientStart: Color.hex(0xF0F3FB),
                gradientEnd: Color.hex(0xE4EAF6),
                blurTint: Color.hex(0xEAF0FF, alpha: 0.18)
            )
        case .editorial:
            return MoodDefaults(
                backgroundStyle: .paper,
                lighting: LightingStyle(shadowRadius: 20, shadowOpacity: 0.18, shadowOffsetY: 12, highlightOpacity: 0.06),
                texture: [.grain, .vignette],
                solidColor: Color.hex(0xF6F1E9),
                gradientStart: Color.hex(0xF6F1E9),
                gradientEnd: Color.hex(0xEEE6DA),
                blurTint: Color.hex(0xE6DFD2, alpha: 0.16)
            )
        }
    }
}

import AppKit
import SwiftUI

/// Les couleurs et dimensions de Pulse, reprises des maquettes
/// (design/pulse-maquettes). Chaque couleur a une version sombre (celle des
/// maquettes) et une version claire : SwiftUI choisit selon le colorScheme
/// de la vue (voir ThemeMode et pulseColorScheme()).
enum PulseTheme {
    // Fonds
    static let background = Color.adaptive(dark: 0x1C1C1E, light: 0xFFFFFF)
    static let sidebar = Color.adaptive(dark: 0x252527, light: 0xEDEDEF)
    static let settingsBackground = Color.adaptive(dark: 0x1E1E20, light: 0xF7F7F9)
    /// Cartes et sections : blanc à 4 %, bordure blanche à 6 %.
    static let card = overlay(0.04)
    static let cardBorder = overlay(0.06)
    /// Bordure des fenêtres : blanc à 8 %.
    static let border = overlay(0.08)
    static let cornerRadius: CGFloat = 14

    // Textes
    static let text = Color.adaptive(dark: 0xF5F5F7, light: 0x1D1D1F)
    static let secondary = Color.adaptive(dark: 0xA1A1A6, light: 0x6E6E73)
    static let tertiary = Color.adaptive(dark: 0x8E8E93, light: 0x8A8A8E)

    // Niveaux
    static let accent = Color.adaptive(dark: 0x64D2FF, light: 0x007AFF)
    /// Textes, barres et anneaux sous le seuil orange : la couleur choisie
    /// dans les réglages (voir NormalColor), assombrie en thème clair si elle
    /// serait trop pâle sur fond blanc.
    static var normal: Color {
        let hex = NormalColor.shared.hex
        return Color.adaptive(dark: hex, light: NormalColor.readableOnLight(hex))
    }
    static let warning = Color.adaptive(dark: 0xFF9F0A, light: 0xFF9500)
    static let critical = Color.adaptive(dark: 0xFF453A, light: 0xFF3B30)
    /// Textes orange ou rouges (projection, avertissements). En thème clair,
    /// des teintes plus foncées que celles des barres et anneaux : contraste
    /// d'au moins 4,5:1 sur tous les fonds clairs de Pulse.
    static let warningText = Color.adaptive(dark: 0xFFB340, light: 0xA84B00)
    static let warningSoftText = Color.adaptive(dark: 0xFFD08A, light: 0x9A5200)
    static let criticalText = Color.adaptive(dark: 0xFF6961, light: 0xD70015)

    // États
    static let connected = Color.adaptive(dark: 0x30D158, light: 0x28B34A)
    static let disconnected = Color(hex: 0x8E8E93)

    // Contrôles
    static let controlFill = overlay(0.08)
    static let segmentTrack = overlay(0.06)
    static let segmentSelected = Color.adaptive(dark: 0x48484A, light: 0xFFFFFF)
    static let popupFill = Color.adaptive(dark: 0x3A3A3C, light: 0xFFFFFF)
    /// Fond d'une ligne de commande à copier : noir à 35 % (5 % en clair).
    static let codeBackground = Color(nsColor: NSColor(name: nil) {
        NSColor(white: 0, alpha: $0.isDark ? 0.35 : 0.05)
    })
    /// Texte d'un bouton sur fond d'accent.
    static let onAccent = Color.adaptive(dark: 0x000000, light: 0xFFFFFF, darkOpacity: 0.85)

    /// Un voile : blanc à `opacity` en sombre, noir (un peu moins) en clair.
    /// Pour les fonds de cartes, pistes de barres, survols et bordures.
    static func overlay(_ opacity: Double) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.isDark
                ? NSColor(white: 1, alpha: opacity)
                : NSColor(white: 0, alpha: opacity * 0.85)
        })
    }

    /// Accent, orange (≥ seuil orange) ou rouge (≥ seuil rouge).
    static func levelColor(_ percent: Double, warning: Int, critical: Int) -> Color {
        if percent >= Double(critical) { return Self.critical }
        if percent >= Double(warning) { return Self.warning }
        return normal
    }

    /// Le texte orange ou rouge d'un % : comme `warning` et `critical` en
    /// thème sombre, plus foncé en clair (4,5:1).
    static let warningLabel = Color.adaptive(dark: 0xFF9F0A, light: 0xA84B00)
    static let criticalLabel = Color.adaptive(dark: 0xFF453A, light: 0xD70015)

    /// Comme levelColor, pour un texte (voir warningLabel).
    static func levelTextColor(_ percent: Double, warning: Int, critical: Int) -> Color {
        if percent >= Double(critical) { return criticalLabel }
        if percent >= Double(warning) { return warningLabel }
        return normal
    }
}

/// Le thème des fenêtres de Pulse (panneau, réglages, widget) : celui de
/// macOS, clair, ou sombre (celui des maquettes). Le thème de départ est
/// écrit au premier lancement (voir ThemeDefault).
enum ThemeMode: String, CaseIterable, Identifiable, Sendable {
    case system, light, dark

    /// Sans thème enregistré ou valide : celui de macOS.
    static let defaultMode = ThemeMode.system

    var id: Self { self }

    var title: String {
        switch self {
        case .system: String(localized: "System")
        case .light: String(localized: "Light")
        case .dark: String(localized: "Dark")
        }
    }

    /// nil : celui de macOS.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    /// Pour les fenêtres AppKit ; nil : celle de macOS.
    var appearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

/// Le thème choisi, partagé par toutes les vues (comme NormalColor).
@Observable
final class ThemeSetting: @unchecked Sendable {
    static let shared = ThemeSetting()
    var mode = ThemeMode.defaultMode
}

/// Applique le thème choisi ; en « Système », garde celui de macOS.
private struct PulseColorScheme: ViewModifier {
    @Environment(\.colorScheme) private var system
    var mode: ThemeMode?

    func body(content: Content) -> some View {
        content.environment(\.colorScheme, (mode ?? ThemeSetting.shared.mode).colorScheme ?? system)
    }
}

extension View {
    /// Le thème de Pulse : celui des réglages, ou `mode` s'il est donné
    /// (le widget lit le sien dans son fichier).
    func pulseColorScheme(_ mode: ThemeMode? = nil) -> some View {
        modifier(PulseColorScheme(mode: mode))
    }
}

extension NSAppearance {
    var isDark: Bool { bestMatch(from: [.darkAqua, .aqua]) == .darkAqua }
}

/// La couleur des pourcentages, barres et anneaux sous le seuil orange.
/// L'app la règle (Réglages › Général) ; le widget la lit dans son fichier.
/// Observable : les vues qui l'affichent se redessinent quand elle change.
@Observable
final class NormalColor: @unchecked Sendable {
    static let shared = NormalColor()
    static let defaultHex: UInt32 = 0x64D2FF

    /// Les couleurs proposées dans les réglages.
    static let presets: [(name: String, hex: UInt32)] = [
        (String(localized: "Sky blue"), 0x64D2FF), (String(localized: "White"), 0xF5F5F7), (String(localized: "Green"), 0x30D158),
        (String(localized: "Mint"), 0x66D4CF), (String(localized: "Indigo"), 0x7D7AFF), (String(localized: "Light gray"), 0xAEAEB2),
        (String(localized: "Sage green"), 0x8FD19E), (String(localized: "Lime"), 0xB5E853), (String(localized: "Turquoise"), 0x40C8E0),
        (String(localized: "Periwinkle"), 0x8AB4F8), (String(localized: "Glacier"), 0xA5E4F0), (String(localized: "Pink"), 0xFF7AB6),
    ]

    var hex: UInt32 = defaultHex

    /// La couleur, assombrie si besoin pour rester lisible sur fond blanc
    /// (contraste d'au moins 3:1, celui des grands textes et des graphiques).
    static func readableOnLight(_ hex: UInt32) -> UInt32 {
        var rgb = [Double((hex >> 16) & 0xFF), Double((hex >> 8) & 0xFF), Double(hex & 0xFF)].map { $0 / 255 }
        func luminance(_ c: [Double]) -> Double {
            let lin = c.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            return 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]
        }
        // Contraste avec le blanc : 1,05 / (L + 0,05) ≥ 3, soit L ≤ 0,3.
        while luminance(rgb) > 0.3 {
            rgb = rgb.map { $0 * 0.95 }
        }
        let channel = { (v: Double) in UInt32((min(max(v, 0), 1) * 255).rounded()) }
        return channel(rgb[0]) << 16 | channel(rgb[1]) << 8 | channel(rgb[2])
    }
}

extension Color {
    /// Une couleur à deux versions, choisie selon le thème de la vue.
    static func adaptive(dark: UInt32, light: UInt32, darkOpacity: Double = 1) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.isDark ? NSColor(hex: dark, alpha: darkOpacity) : NSColor(hex: light)
        })
    }

    /// Une couleur à partir de son code hexadécimal, par ex. 0x1C1C1E.
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity)
    }
}

extension NSColor {
    convenience init(hex: UInt32, alpha: Double = 1) {
        self.init(
            srgbRed: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            alpha: alpha)
    }
}

extension ServiceLogo.Kind {
    /// La couleur de l'IA, utilisée en fond teinté derrière son logo.
    var tint: Color {
        switch self {
        case .claude: Color(red: 217 / 255, green: 119 / 255, blue: 87 / 255)
        case .chatGpt: .white
        case .gemini: Color(red: 94 / 255, green: 92 / 255, blue: 230 / 255)
        case .copilot: Color(red: 191 / 255, green: 90 / 255, blue: 242 / 255)
        }
    }

    /// La couleur du logo sur fond clair : la couleur de l'IA, ou du noir.
    var inkOnLight: Color {
        self == .chatGpt ? .black.opacity(0.85) : tint
    }

    /// La couleur du logo sur ce fond teinté.
    var ink: Color {
        switch self {
        case .claude: Color(hex: 0xF0A487)
        case .chatGpt: Color(hex: 0xE5E5EA)
        case .gemini: Color(hex: 0xB4B3FF)
        case .copilot: Color(hex: 0xDDA6F7)
        }
    }

    /// `ink` en thème sombre, `inkOnLight` en thème clair.
    var themedInk: Color {
        let dark = NSColor(ink), light = NSColor(inkOnLight)
        return Color(nsColor: NSColor(name: nil) { $0.isDark ? dark : light })
    }
}

extension View {
    /// Chiffres à largeur fixe, et transition douce quand la valeur change.
    func animatedNumber(_ value: Double) -> some View {
        monospacedDigit()
            .contentTransition(.numericText(value: value))
            .animation(.smooth(duration: 0.4), value: value)
    }
}

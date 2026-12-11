import AppKit
import PulseCore
import SwiftUI

/// La fenêtre Réglages (maquettes design/pulse-maquettes/Settings.dc.html et
/// SettingsGeneral.dc.html) : barre latérale avec Général, Alertes et les IA,
/// et la page choisie à droite.
struct SettingsView: View {
    let app: AppModel

    /// La page affichée : "general", "alerts" ou la clé d'une IA. La fenêtre
    /// d'une IA le change pour ouvrir directement sa page.
    @AppStorage(SettingsTab.storageKey) private var tab = SettingsTab.general

    var body: some View {
        // Deux colonnes fixes plutôt que NavigationSplitView : sur macOS 26,
        // sa barre latérale flotte dans un panneau vitré, loin de la maquette.
        HStack(spacing: 0) {
            SettingsSidebar(app: app, selection: $tab)
                .frame(width: 210)
                .overlay(alignment: .trailing) {
                    Rectangle().fill(PulseTheme.cardBorder).frame(width: 1)
                }
            ScrollView {
                page
                    .padding(EdgeInsets(top: 22, leading: 28, bottom: 24, trailing: 28))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.automatic)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(PulseTheme.settingsBackground)
        }
        .ignoresSafeArea()
        .frame(minWidth: 780)
        .foregroundStyle(PulseTheme.text)
        .pulseColorScheme()
    }

    @ViewBuilder
    private var page: some View {
        switch tab {
        case SettingsTab.alerts:
            AlertsSettingsPage(alerts: app.alertCenter, services: app.services.map(\.service))
        default:
            if let model = app.services.first(where: { $0.service.storageKey == tab }) {
                ServiceSettingsPage(app: app, model: model)
                    .id(tab)
            } else {
                GeneralSettingsPage(app: app)
            }
        }
    }
}

enum SettingsTab {
    static let storageKey = "settingsTab"
    static let general = "general"
    static let alerts = "alerts"
}

// MARK: - Barre latérale

private struct SettingsSidebar: View {
    let app: AppModel
    @Binding var selection: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            // La place des boutons de la fenêtre (fermer, réduire).
            Color.clear.frame(height: 32)

            row(SettingsTab.general, title: String(localized: "General")) {
                SymbolBadge(systemImage: "gearshape.fill", color: Color(hex: 0x636366))
            }
            row(SettingsTab.alerts, title: String(localized: "Alerts")) {
                SymbolBadge(systemImage: "bell.fill", color: PulseTheme.warning)
            }

            Text(String(localized: "Tracked AIs").uppercased(with: AppLocale.current))
                .font(.system(size: 11, weight: .semibold))
                .kerning(0.44)
                .foregroundStyle(PulseTheme.tertiary)
                .padding(EdgeInsets(top: 16, leading: 10, bottom: 6, trailing: 10))
                .accessibilityAddTraits(.isHeader)

            ForEach(app.services, id: \.service) { model in
                let isConnected = model.isEnabled && model.isSignedIn
                row(model.service.storageKey, title: model.service.title, trailing: {
                    StatusDot(color: isConnected ? PulseTheme.connected : PulseTheme.disconnected, size: 7)
                        .accessibilityLabel(isConnected ? String(localized: "connected") : (model.isEnabled ? String(localized: "not connected") : String(localized: "not tracked")))
                }) {
                    LogoBadge(kind: model.service.logoKind, size: 16)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(EdgeInsets(top: 14, leading: 10, bottom: 14, trailing: 10))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(PulseTheme.sidebar)
        .ignoresSafeArea()
    }

    private func row(
        _ tab: String, title: String,
        @ViewBuilder trailing: () -> some View = { EmptyView() },
        @ViewBuilder icon: () -> some View
    ) -> some View {
        let isSelected = selection == tab
        return Button {
            selection = tab
        } label: {
            HStack(spacing: 10) {
                icon()
                Text(title)
                    .font(.system(size: 13))
                    .foregroundStyle(PulseTheme.text)
                Spacer(minLength: 4)
                trailing()
            }
            .padding(.horizontal, 10)
            .frame(height: 34)
            .background(isSelected ? PulseTheme.overlay(0.08) : .clear, in: RoundedRectangle(cornerRadius: 7))
            .contentShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// Pastille de 22 pt avec un symbole blanc (Général, Alertes).
private struct SymbolBadge: View {
    let systemImage: String
    let color: Color

    var body: some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(color)
            .frame(width: 22, height: 22)
            .overlay {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
            }
    }
}

// MARK: - Général

private struct GeneralSettingsPage: View {
    let app: AppModel

    var body: some View {
        @Bindable var menuBar = app.menuBar
        @Bindable var launchAtLogin = app.launchAtLogin
        VStack(alignment: .leading, spacing: 16) {
            PageTitle(String(localized: "General"))

            SettingsSection(title: String(localized: "Menu bar style")) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(MenuBarStyle.allCases) { style in
                        StyleCard(style: style, isSelected: menuBar.style == style) {
                            withAnimation(.smooth(duration: 0.2)) { menuBar.style = style }
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }

            SettingsSection(padding: EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16), spacing: 0) {
                SettingsRow(
                    title: String(localized: "Theme"),
                    subtitle: String(localized: "For the Pulse window, settings and widgets. The menu bar follows macOS."),
                    showsDivider: false
                ) {
                    SegmentedControl(
                        options: ThemeMode.allCases.map { ($0, $0.title) },
                        selection: $menuBar.theme,
                        label: String(localized: "Theme"))
                }
            }

            ColorSection(menuBar: menuBar)

            SettingsSection(padding: EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16), spacing: 0) {
                SettingsRow(
                    title: String(localized: "Group the AIs into a single item"),
                    subtitle: menuBar.style == .compact
                        ? String(localized: "The Compact style always shows a single item")
                        : String(localized: "Off: each AI has its own icon, movable with ⌘")
                ) {
                    PulseSwitch(isOn: $menuBar.groupsServices, label: String(localized: "Group the AIs"))
                        .disabled(menuBar.style == .compact)
                }
                SettingsRow(
                    title: String(localized: "Hide an AI while it's below"),
                    subtitle: String(localized: "The bar stays quiet until it matters")
                ) {
                    PopupMenu(
                        options: MenuBarPreferences.hideOptions.map { ($0, $0 == 0 ? String(localized: "Never") : String(localized: "\($0)%")) },
                        selection: $menuBar.hideBelow,
                        label: String(localized: "Hiding threshold"))
                }
                SettingsRow(
                    title: String(localized: "Open Pulse at login"),
                    subtitle: launchAtLogin.needsApproval
                        ? String(localized: "macOS is waiting for your approval in System Settings › General › Login Items.")
                        : nil,
                    showsDivider: launchAtLogin.errorMessage == nil
                ) {
                    HStack(spacing: 10) {
                        if launchAtLogin.needsApproval {
                            Button("Open System Settings") { launchAtLogin.openSystemSettings() }
                                .buttonStyle(.pulse)
                        }
                        PulseSwitch(isOn: $launchAtLogin.isEnabled, label: String(localized: "Open at login"))
                    }
                }
                if let error = launchAtLogin.errorMessage {
                    SettingsNote(error, color: PulseTheme.warningText)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .overlay(alignment: .bottom) { Rectangle().fill(PulseTheme.cardBorder).frame(height: 1) }
                }
                SettingsRow(
                    title: String(localized: "Show on the lock screen"),
                    subtitle: LockScreenWindow.isAvailable
                        ? String(localized: "Experimental: each AI's logo, % and projection, under the clock. Visible to anyone in front of the Mac.")
                        : String(localized: "Not available on this version of macOS"),
                    showsDivider: false
                ) {
                    PulseSwitch(isOn: $menuBar.showsOnLockScreen, label: String(localized: "Show on the lock screen"))
                        .disabled(!LockScreenWindow.isAvailable)
                }
                .opacity(LockScreenWindow.isAvailable ? 1 : 0.6)
                .overlay(alignment: .bottom) { Rectangle().fill(PulseTheme.cardBorder).frame(height: 1) }
                SettingsRow(
                    title: String(localized: "SketchyBar integration"),
                    subtitle: SketchyBarExporter.isInstalled
                        ? String(localized: "Writes ~/Library/Application Support/Pulse/usage.json and notifies SketchyBar on every refresh.")
                        : String(localized: "SketchyBar isn't installed: Pulse will only write ~/Library/Application Support/Pulse/usage.json."),
                    showsDivider: false
                ) {
                    PulseSwitch(isOn: $menuBar.sketchyBarEnabled, label: String(localized: "SketchyBar integration"))
                }
            }

            LanguageSection(language: app.language)

            UpdatesSection(updater: app.updater)
        }
        .onAppear { launchAtLogin.reload() }
    }
}

/// « Langue / Language » : le titre est dans les deux langues, pour qu'on
/// trouve le réglage même dans une interface qu'on ne lit pas.
private struct LanguageSection: View {
    @Bindable var language: LanguageSetting

    var body: some View {
        SettingsSection(padding: EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16), spacing: 0) {
            SettingsRow(
                title: "Langue / Language",
                subtitle: String(localized: "The widget follows the macOS language"),
                showsDivider: language.needsRestart
            ) {
                PopupMenu(
                    options: AppLanguage.allCases.map { ($0, $0.title) },
                    selection: $language.choice,
                    label: "Langue / Language")
            }
            if language.needsRestart {
                SettingsRow(title: String(localized: "Restart Pulse to apply"), showsDivider: false) {
                    Button("Restart") { language.restart() }
                        .buttonStyle(.pulse)
                }
            }
        }
    }
}

/// La couleur des pourcentages, barres et anneaux sous le seuil orange :
/// une pastille par couleur proposée, ou une couleur personnalisée.
private struct ColorSection: View {
    @Bindable var menuBar: MenuBarPreferences

    var body: some View {
        let isPreset = NormalColor.presets.contains { $0.hex == menuBar.normalColorHex }
        SettingsSection(title: String(localized: "Color")) {
            HStack(spacing: 8) {
                ForEach(NormalColor.presets, id: \.hex) { preset in
                    swatch(preset.hex, name: preset.name)
                }
            }
            HStack(spacing: 10) {
                ColorPicker(selection: customColor, supportsOpacity: false) {
                    Text("Custom").font(.system(size: 13))
                }
                .fixedSize()
                if !isPreset {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(PulseTheme.secondary)
                }
                Spacer()
                if menuBar.normalColorHex != NormalColor.defaultHex {
                    Button("Default Color") { menuBar.normalColorHex = NormalColor.defaultHex }
                        .buttonStyle(.pulse)
                }
            }
            SettingsNote(String(localized: "For percentages, bars and rings below the orange threshold, in the menu bar, windows and widgets. Orange and red stay the threshold colors."))
        }
    }

    private func swatch(_ hex: UInt32, name: String) -> some View {
        let isSelected = menuBar.normalColorHex == hex
        return Button {
            withAnimation(.smooth(duration: 0.2)) { menuBar.normalColorHex = hex }
        } label: {
            Circle()
                .fill(Color(hex: hex))
                .frame(width: 22, height: 22)
                .padding(3)
                .overlay {
                    Circle().strokeBorder(isSelected ? PulseTheme.text : .clear, lineWidth: 2)
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    /// Le sélecteur de couleurs de macOS, enregistré en 0xRRGGBB.
    private var customColor: Binding<Color> {
        Binding {
            Color(hex: menuBar.normalColorHex)
        } set: { color in
            guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { return }
            let channel = { (value: CGFloat) in UInt32((min(max(value, 0), 1) * 255).rounded()) }
            menuBar.normalColorHex = channel(rgb.redComponent) << 16 | channel(rgb.greenComponent) << 8 | channel(rgb.blueComponent)
        }
    }
}

/// Une carte de style : aperçu sur fond noir, nom et description. Bordure
/// bleue de 2 pt quand elle est choisie.
private struct StyleCard: View {
    let style: MenuBarStyle
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                StylePreview(style: style)
                    .environment(\.colorScheme, .dark) // une barre sombre, quel que soit le thème
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(Color(hex: 0x0E0E10), in: RoundedRectangle(cornerRadius: 7))
                VStack(alignment: .leading, spacing: 2) {
                    Text(style.title)
                        .font(.system(size: 13, weight: .semibold))
                    Text(style.subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(PulseTheme.secondary)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(
                isSelected ? PulseTheme.accent.opacity(0.08) : PulseTheme.overlay(0.03),
                in: RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(isSelected ? PulseTheme.accent : PulseTheme.overlay(0.08), lineWidth: 2))
            .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

/// La barre des menus en miniature, avec les valeurs de la maquette.
private struct StylePreview: View {
    let style: MenuBarStyle

    var body: some View {
        HStack(spacing: 6) {
            switch style {
            case .logoPercent:
                HStack(spacing: 2) {
                    LogoBadge(kind: .claude, size: 9)
                    Text(verbatim: "78%").foregroundStyle(PulseTheme.warning)
                }
                HStack(spacing: 2) {
                    LogoBadge(kind: .chatGpt, size: 9)
                    Text(verbatim: "42%")
                }
                Text(verbatim: "+2")
                    .fontWeight(.medium)
                    .foregroundStyle(PulseTheme.secondary)
            case .rings:
                UsageRing(percent: 78, color: PulseTheme.warning, size: 14)
                UsageRing(percent: 42, color: PulseTheme.normal, size: 14)
                UsageRing(percent: 12, color: PulseTheme.normal, size: 14)
            case .compact:
                PulseGlyph()
                    .stroke(PulseTheme.warning, style: StrokeStyle(lineWidth: 2.6 * 13 / 24, lineCap: .round, lineJoin: .round))
                    .frame(width: 13, height: 13)
                Text(verbatim: "78%").foregroundStyle(PulseTheme.warning)
                Text(verbatim: "· 15:32")
                    .fontWeight(.medium)
                    .foregroundStyle(PulseTheme.secondary)
            }
        }
        .font(.system(size: 11, weight: .semibold))
        .monospacedDigit()
        .lineLimit(1)
        .padding(.horizontal, 6)
        .accessibilityHidden(true)
    }
}

// MARK: - Mises à jour

private struct UpdatesSection: View {
    @Bindable var updater: Updater

    var body: some View {
        SettingsSection(title: String(localized: "Updates"), padding: EdgeInsets(top: 14, leading: 16, bottom: 12, trailing: 16), spacing: 0) {
            SettingsRow(title: String(localized: "Installed version")) {
                Text(verbatim: updater.displayVersion)
                    .font(.system(size: 13))
                    .monospacedDigit()
                    .foregroundStyle(PulseTheme.secondary)
            }
            .padding(.top, 4)
            SettingsRow(title: String(localized: "Check automatically"), subtitle: String(localized: "At launch, then every day")) {
                PulseSwitch(isOn: $updater.automaticChecks, label: String(localized: "Check automatically"))
            }
            status
            SettingsNote(String(localized: "Updates come from Pulse's GitHub releases. Every download is verified (SHA-256 checksum) before installing."))
                .padding(.top, 10)
        }
    }

    @ViewBuilder
    private var status: some View {
        switch updater.phase {
        case .available(let info):
            VStack(alignment: .leading, spacing: 8) {
                Label("Pulse \(info.version) is available", systemImage: "arrow.down.circle.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(PulseTheme.accent)
                if !info.notes.isEmpty {
                    Text(ReleaseNotes.localized(info.notes))
                        .font(.system(size: 12))
                        .foregroundStyle(PulseTheme.secondary)
                        .lineLimit(8)
                        .textSelection(.enabled)
                }
                HStack(spacing: 10) {
                    Button("Install and Relaunch") {
                        Task { await updater.install(info) }
                    }
                    .buttonStyle(.pulsePrimary)
                    if let page = URL(string: info.pageUrl), !info.pageUrl.isEmpty {
                        Link("View on GitHub", destination: page)
                            .font(.system(size: 12))
                    }
                }
            }
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .bottom) { Rectangle().fill(PulseTheme.cardBorder).frame(height: 1) }
        case .downloading(let info):
            progressRow(String(localized: "Downloading Pulse \(info.version)…"))
        case .installing:
            progressRow(String(localized: "Installing… Pulse will restart."))
        default:
            let text = statusText
            SettingsRow(title: text.title, subtitle: text.subtitle) {
                if case .checking = updater.phase {
                    ProgressView().controlSize(.small)
                } else {
                    Button("Check for Updates") {
                        Task { await updater.check(.user) }
                    }
                    .buttonStyle(.pulse)
                }
            }
        }
    }

    private func progressRow(_ text: String) -> some View {
        SettingsRow(title: text) {
            ProgressView().controlSize(.small)
        }
    }

    private var statusText: (title: String, subtitle: String?) {
        switch updater.phase {
        case .checking:
            return (String(localized: "Checking for updates…"), nil)
        case .upToDate:
            guard let lastCheck = updater.lastCheck else { return (String(localized: "Pulse is up to date"), nil) }
            return (String(localized: "Pulse is up to date"), String(localized: "Checked at \(UsageFormat.hourMinute(lastCheck))"))
        case .failed(let message):
            return (String(localized: "The check failed"), message)
        default:
            return (String(localized: "Not checked yet"), nil)
        }
    }
}

import AppKit
import PulseCore
import SwiftUI

/// La page d'une IA dans les réglages (maquette
/// design/pulse-maquettes/Settings.dc.html) : suivi, connexion, affichage,
/// aperçu et actualisation.
struct ServiceSettingsPage: View {
    let app: AppModel
    @Bindable var model: UsageModel

    private var service: AiService { model.service }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                PageTitle(service.title)
                Spacer()
                HStack(spacing: 10) {
                    Text("Track")
                        .font(.system(size: 13))
                        .foregroundStyle(PulseTheme.secondary)
                    PulseSwitch(isOn: $model.isEnabled, label: String(localized: "Track \(service.title)"))
                }
            }
            if !model.isEnabled {
                SettingsNote(String(localized: "When not tracked, \(service.title) is removed from the menu bar and Pulse stops making any request for it."))
            }

            if service == .claude {
                ClaudeConnectionSection(app: app, model: model)
            } else {
                AccountConnectionSection(app: app, model: model)
            }
            DisplaySection(model: model)
            PreviewSection(app: app, model: model)
        }
    }
}

// MARK: - Connexion

/// Claude : Claude Code, ou le compte claude.ai connecté dans Pulse.
private struct ClaudeConnectionSection: View {
    let app: AppModel
    let model: UsageModel

    @AppStorage(ClaudeAuthMethod.storageKey) private var method = ClaudeAuthMethod.claudeCode

    var body: some View {
        SettingsSection(title: String(localized: "Connection")) {
            SegmentedControl(
                options: ClaudeAuthMethod.allCases.map { ($0, $0.title) },
                selection: $method,
                label: String(localized: "Connection method"))
            .onChange(of: method) { model.refreshNow() }

            switch method {
            case .claudeCode:
                ConnectionStatusLine(
                    model: model, method: String(localized: "via Claude Code"),
                    plan: app.claudeAccount.plan
                ) {
                    RefreshButton(model: model)
                }
                CliInstructions(service: .claude, isSignedIn: model.isSignedIn)
            case .claudeAi:
                let connected = app.claudeAccount.claudeAiConnected
                ConnectionStatusLine(model: model, method: String(localized: "with your claude.ai account")) {
                    if connected {
                        Button("Sign Out") { app.disconnectClaudeAi() }
                            .buttonStyle(.pulse)
                    } else {
                        Button("Sign In…") { WindowRouter.shared.show(WindowID.claudeLogin) }
                            .buttonStyle(.pulsePrimary)
                    }
                }
            }
        }
    }
}

/// ChatGPT, Gemini, Copilot : l'outil en ligne de commande, ou un compte
/// connecté dans Pulse.
private struct AccountConnectionSection: View {
    let app: AppModel
    let model: UsageModel
    @AppStorage private var method: ConnectionMethod

    init(app: AppModel, model: UsageModel) {
        self.app = app
        self.model = model
        _method = AppStorage(wrappedValue: .cli, ConnectionMethod.storageKey(for: model.service))
    }

    private var service: AiService { model.service }

    var body: some View {
        SettingsSection(title: String(localized: "Connection")) {
            SegmentedControl(
                options: [(ConnectionMethod.cli, service.cliName), (.account, service.accountName)],
                selection: $method,
                label: String(localized: "Connection method"))
            .onChange(of: method) { model.refreshNow() }

            switch method {
            case .cli:
                ConnectionStatusLine(model: model, method: String(localized: "via \(service.cliName)")) {
                    RefreshButton(model: model)
                }
                CliInstructions(service: service, isSignedIn: model.isSignedIn)
            case .account:
                let connected = app.account(for: service)?.isConnected == true
                ConnectionStatusLine(model: model, method: String(localized: "with your \(service.accountNameInSentence)")) {
                    if connected {
                        Button("Sign Out") { app.disconnectAccount(service) }
                            .buttonStyle(.pulse)
                    } else {
                        signInButton
                    }
                }
                if !connected {
                    signInNote
                }
            }
        }
    }

    @ViewBuilder
    private var signInButton: some View {
        switch service {
        case .chatGpt:
            Button("Sign In…") { WindowRouter.shared.show(WindowID.chatGptLogin) }
                .buttonStyle(.pulsePrimary)
        case .copilot:
            Button("Sign In…") { WindowRouter.shared.show(WindowID.githubLogin) }
                .buttonStyle(.pulsePrimary)
        case .gemini:
            if case .waiting = app.googleSignIn.phase {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Button("Cancel") { app.googleSignIn.cancel() }
                        .buttonStyle(.pulse)
                }
            } else {
                Button("Sign In with Google…") { app.signInWithGoogle() }
                    .buttonStyle(.pulsePrimary)
            }
        case .claude:
            EmptyView()
        }
    }

    @ViewBuilder
    private var signInNote: some View {
        switch service {
        case .chatGpt:
            SettingsNote(String(localized: "Sign in with your account's email address: signing in with Google, Apple or Microsoft may be refused in this window."))
        case .gemini:
            switch app.googleSignIn.phase {
            case .waiting:
                SettingsNote(String(localized: "Signing in in your browser…"))
            case .failed(let message):
                SettingsNote(message, color: PulseTheme.warningText)
            case .idle:
                EmptyView()
            }
        case .claude, .copilot:
            EmptyView()
        }
    }
}

/// « ● Connecté via Claude Code · plan Max », un bouton à droite, et le
/// détail du problème s'il y en a un.
private struct ConnectionStatusLine<Trailing: View>: View {
    let model: UsageModel
    /// « via Claude Code », « avec le compte ChatGPT ».
    let method: String
    var plan: String?
    @ViewBuilder let trailing: Trailing

    var body: some View {
        let status = ConnectionStatus(model: model, method: method, plan: plan)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                StatusDot(color: status.color)
                Text(status.title)
                    .font(.system(size: 13))
                Spacer(minLength: 8)
                trailing
            }
            if model.isEnabled, model.state != nil,
                let message = StateMessage.message(
                    for: model.state, service: model.service, refreshInterval: model.refreshInterval)
            {
                SettingsNote(message.text)
            }
        }
    }
}

private struct ConnectionStatus {
    let title: String
    let color: Color

    @MainActor
    init(model: UsageModel, method: String, plan: String?) {
        guard model.isEnabled else {
            (title, color) = (String(localized: "Not tracked"), PulseTheme.disconnected)
            return
        }
        switch model.state {
        case nil: (title, color) = (String(localized: "Checking…"), PulseTheme.disconnected)
        case .ok:
            let planText = plan.map { String(localized: " · \($0) plan") } ?? ""
            (title, color) = (String(localized: "Connected \(method)\(planText)"), PulseTheme.connected)
        case .offline: (title, color) = (String(localized: "Offline"), PulseTheme.disconnected)
        case .notConnected: (title, color) = (String(localized: "Not connected"), PulseTheme.disconnected)
        case .expired: (title, color) = (String(localized: "Sign-in expired"), PulseTheme.warning)
        case .blocked: (title, color) = (String(localized: "Connected, access blocked"), PulseTheme.warning)
        case .unavailable: (title, color) = (String(localized: "Data unavailable"), PulseTheme.warning)
        }
    }
}

private struct RefreshButton: View {
    let model: UsageModel

    var body: some View {
        Button("Check Now") { model.refreshNow() }
            .buttonStyle(.pulse)
            .disabled(!model.isEnabled || model.isRefreshing)
    }
}

/// Les IA connectées par un outil en ligne de commande. Pulse lit leurs
/// identifiants sans jamais les modifier : la connexion et la déconnexion se
/// font dans l'outil, d'où la commande à la place de « Se déconnecter ».
private struct CliInstructions: View {
    let service: AiService
    let isSignedIn: Bool

    var body: some View {
        let instruction = isSignedIn ? service.logoutInstruction : service.loginInstruction
        VStack(alignment: .leading, spacing: 8) {
            Text(isSignedIn ? String(localized: "To sign out, in Terminal:") : String(localized: "To sign in, in Terminal:"))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(PulseTheme.secondary)
            if let command = instruction.command {
                HStack(spacing: 8) {
                    Text(command)
                        .font(.system(size: 12, design: .monospaced))
                        .textSelection(.enabled)
                        .padding(.horizontal, 10)
                        .frame(height: 28)
                        .background(PulseTheme.codeBackground, in: RoundedRectangle(cornerRadius: 7))
                    Button("Copy") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(command, forType: .string)
                    }
                    .buttonStyle(.pulse)
                    Button("Open Terminal") {
                        NSWorkspace.shared.openApplication(
                            at: URL(fileURLWithPath: "/System/Applications/Utilities/Terminal.app"),
                            configuration: NSWorkspace.OpenConfiguration())
                    }
                    .buttonStyle(.pulse)
                }
            }
            SettingsNote(instruction.note)
        }
        .padding(.top, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) {
            Rectangle().fill(PulseTheme.cardBorder).frame(height: 1)
        }
    }
}

private struct CliInstruction {
    let command: String?
    let note: String
}

extension AiService {
    /// L'outil en ligne de commande qui fournit les identifiants.
    var cliName: String {
        switch self {
        case .claude: "Claude Code"
        case .chatGpt: String(localized: "Codex CLI")
        case .gemini: String(localized: "Gemini CLI")
        case .copilot: String(localized: "GitHub CLI")
        }
    }

    /// Le compte qu'on peut connecter directement dans Pulse.
    var accountName: String {
        switch self {
        case .claude: String(localized: "claude.ai account")
        case .chatGpt: String(localized: "ChatGPT account")
        case .gemini: String(localized: "Google account")
        case .copilot: String(localized: "GitHub account")
        }
    }

    /// Le compte, au milieu d'une phrase : « your ChatGPT account »,
    /// « votre compte ChatGPT » (sans majuscule en français).
    var accountNameInSentence: String {
        switch self {
        case .claude: String(localized: "account.inSentence.claude", defaultValue: "claude.ai account", comment: "Mid-sentence, after 'your'")
        case .chatGpt: String(localized: "account.inSentence.chatgpt", defaultValue: "ChatGPT account", comment: "Mid-sentence, after 'your'")
        case .gemini: String(localized: "account.inSentence.gemini", defaultValue: "Google account", comment: "Mid-sentence, after 'your'")
        case .copilot: String(localized: "account.inSentence.copilot", defaultValue: "GitHub account", comment: "Mid-sentence, after 'your'")
        }
    }

    fileprivate var loginInstruction: CliInstruction {
        switch self {
        case .claude:
            CliInstruction(command: "claude", note: String(localized: "In Claude Code, type /login. Pulse then reads the token from the Keychain."))
        case .chatGpt:
            CliInstruction(command: "codex login", note: String(localized: "Sign in with your ChatGPT account in the browser that opens."))
        case .gemini:
            CliInstruction(command: "gemini", note: String(localized: "Choose “Login with Google”, then sign in in the browser."))
        case .copilot:
            CliInstruction(command: "gh auth login", note: String(localized: "If gh isn't installed: brew install gh."))
        }
    }

    fileprivate var logoutInstruction: CliInstruction {
        switch self {
        case .claude:
            CliInstruction(command: "claude", note: String(localized: "In Claude Code, type /logout. Pulse never changes its credentials."))
        case .chatGpt:
            CliInstruction(command: "codex logout", note: String(localized: "Pulse never changes Codex's credentials."))
        case .gemini:
            CliInstruction(command: nil, note: String(localized: "In Gemini CLI, type /auth to switch accounts. Pulse never changes its credentials."))
        case .copilot:
            CliInstruction(command: "gh auth logout", note: String(localized: "Pulse never changes GitHub CLI's credentials."))
        }
    }
}


// MARK: - Affichage

/// Valeur et format dans la barre, seuils orange et rouge.
private struct DisplaySection: View {
    let model: UsageModel

    var body: some View {
        @Bindable var settings = model.settings
        SettingsSection(title: String(localized: "Display"), spacing: 14) {
            HStack(alignment: .top, spacing: 24) {
                labeled(String(localized: "Value in the bar")) {
                    SegmentedControl(
                        options: displayOptions, selection: $settings.display,
                        height: 26, fills: true, label: String(localized: "Value in the bar"))
                }
                labeled(String(localized: "Format")) {
                    SegmentedControl(
                        options: ValueMode.allCases.map { ($0, $0.title) }, selection: $settings.valueMode,
                        height: 26, fills: true, label: String(localized: "Format"))
                }
            }
            HStack(alignment: .top, spacing: 24) {
                ThresholdSlider(
                    title: String(localized: "Orange threshold"), value: $settings.thresholds.warning,
                    range: 5...(settings.thresholds.critical - 5), color: PulseTheme.warning,
                    textColor: PulseTheme.warningLabel)
                .frame(maxWidth: .infinity)
                ThresholdSlider(
                    title: String(localized: "Red threshold"), value: $settings.thresholds.critical,
                    range: (settings.thresholds.warning + 5)...100, color: PulseTheme.critical,
                    textColor: PulseTheme.criticalLabel)
                .frame(maxWidth: .infinity)
            }
            .padding(.top, 2)
            SettingsNote(String(localized: "Thresholds apply to the % used, even when the bar shows what's left."))
        }
    }

    private func labeled(_ title: String, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 13))
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// « Session », « Semaine »… d'après les limites de l'IA, quand elles
    /// sont connues.
    private var displayOptions: [(value: BarDisplay, title: String)] {
        let labels = model.windows.map { LimitLabel.short($0.label) }
        return [
            (.first, labels.first ?? String(localized: "1st limit")),
            (.second, labels.count > 1 ? labels[1] : String(localized: "2nd limit")),
            (.both, String(localized: "Both")),
        ]
    }

}

// MARK: - Aperçu et actualisation

private struct PreviewSection: View {
    let app: AppModel
    @Bindable var model: UsageModel

    /// Valeurs d'exemple tant que l'IA n'a rien renvoyé (celles de la maquette).
    private static let sample = [
        UsageWindow(label: "Session", percent: 78, resetsAt: nil, projectedFullAt: nil),
        UsageWindow(label: "Semaine", percent: 41, resetsAt: nil, projectedFullAt: nil),
    ]

    var body: some View {
        SettingsSection(padding: EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)) {
            HStack(spacing: 14) {
                Text("Preview").font(.system(size: 13))
                chip
                    .help(model.windows.isEmpty ? String(localized: "Sample values") : String(localized: "Current values"))
                Spacer(minLength: 12)
                Text("Refresh every").font(.system(size: 13))
                PopupMenu(
                    options: ServiceSettings.intervals.map { ($0, UsageFormat.interval($0)) },
                    selection: $model.refreshInterval,
                    label: String(localized: "Refresh every"))
            }
        }
    }

    /// La puce sur fond noir, dans le style choisi pour la barre des menus.
    private var chip: some View {
        let palette = BarPalette(isDark: true)
        let entry = previewEntry
        return Group {
            if app.menuBar.style == .rings {
                RingEntryView(entry: entry, palette: palette)
            } else {
                LogoPercentEntryView(entry: entry, palette: palette)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 22)
        .background(Color.black, in: RoundedRectangle(cornerRadius: 6))
        .environment(\.colorScheme, .dark) // une barre sombre, quel que soit le thème
    }

    private var previewEntry: BarEntry {
        let settings = model.settings
        let windows = model.windows.isEmpty ? Self.sample : model.windows
        let content = UsageModel.barContent(windows: windows, settings: settings)
        let shown = settings.display.select(windows)
        return BarEntry(
            kind: model.service.logoKind,
            title: model.service.title,
            text: content.text,
            ringPercent: shown.map(\.percent).max().map(settings.valueMode.value(forUsed:)),
            level: content.level)
    }
}

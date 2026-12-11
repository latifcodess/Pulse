import Observation
import PulseCore

/// Tous les services suivis par l'app.
@MainActor
@Observable
final class AppModel {
    let monitor: AiMonitor
    let claudeAccount: ClaudeAccount
    /// Comptes connectés dans Pulse (méthode « compte » au lieu de l'outil CLI).
    let chatgptAccount: ServiceAccount
    let geminiAccount: ServiceAccount
    let copilotAccount: ServiceAccount
    let googleSignIn = GoogleSignIn()
    /// Créé au lancement : il retient la langue de ce lancement.
    let language = LanguageSetting()
    let claude: UsageModel
    let chatgpt: UsageModel
    let gemini: UsageModel
    let copilot: UsageModel
    let launchAtLogin = LaunchAtLogin()
    let alertCenter = AlertCenter()
    let updater = Updater()
    /// Les points du graphique de la fenêtre de chaque IA.
    let history = UsageHistoryRecorder()
    /// Style de la barre des menus, regroupement, masquage.
    let menuBar = MenuBarPreferences()
    private let widgetExporter = WidgetExporter()
    private let sketchyBar = SketchyBarExporter()

    /// Dans l'ordre de la barre des menus et des onglets des réglages.
    var services: [UsageModel] { [claude, chatgpt, gemini, copilot] }

    /// Les IA suivies.
    var followed: [UsageModel] { services.filter(\.isEnabled) }

    /// L'IA suivie la plus proche de sa limite, parmi `candidates` (par
    /// défaut les IA suivies). Sans valeur connue : la première.
    func nearest(among candidates: [UsageModel]? = nil) -> UsageModel? {
        let models = candidates ?? followed
        let known = models.compactMap { model in model.highestPercent.map { (model, $0) } }
        return known.max { $0.1 < $1.1 }?.0 ?? models.first
    }

    init() {
        let monitor = AiMonitor()
        self.monitor = monitor
        let claudeAccount = ClaudeAccount()
        self.claudeAccount = claudeAccount
        let chatgptAccount = ServiceAccount(service: .chatGpt, secret: .chatGptSession)
        let geminiAccount = ServiceAccount(service: .gemini, secret: .googleRefreshToken)
        let copilotAccount = ServiceAccount(service: .copilot, secret: .githubToken)
        self.chatgptAccount = chatgptAccount
        self.geminiAccount = geminiAccount
        self.copilotAccount = copilotAccount

        claude = UsageModel(service: .claude) {
            await claudeAccount.fetchState(monitor: monitor)
        }
        // Pour les autres IA : l'outil CLI, ou le compte connecté dans Pulse.
        chatgpt = UsageModel(service: .chatGpt) {
            switch ConnectionMethod.current(for: .chatGpt) {
            case .cli:
                return await Task.detached(priority: .utility) { monitor.refreshChatgpt() }.value
            case .account:
                guard let cookie = await chatgptAccount.readSecret() else { return .notConnected }
                return await Task.detached(priority: .utility) { monitor.refreshChatgptAccount(sessionCookie: cookie) }.value
            }
        }
        gemini = UsageModel(service: .gemini) {
            switch ConnectionMethod.current(for: .gemini) {
            case .cli:
                return await Task.detached(priority: .utility) { monitor.refreshGemini() }.value
            case .account:
                guard let token = await geminiAccount.readSecret() else { return .notConnected }
                return await Task.detached(priority: .utility) { monitor.refreshGeminiAccount(refreshToken: token) }.value
            }
        }
        copilot = UsageModel(service: .copilot) {
            switch ConnectionMethod.current(for: .copilot) {
            case .cli:
                return await Task.detached(priority: .utility) { monitor.refreshCopilot() }.value
            case .account:
                guard let token = await copilotAccount.readSecret() else { return .notConnected }
                return await Task.detached(priority: .utility) { monitor.refreshCopilotAccount(token: token) }.value
            }
        }
        for model in services {
            model.onNewState = { [alertCenter, weak self] service, state in
                alertCenter.handle(service: service, state: state)
                if case .ok(let usage) = state {
                    self?.history.record(service, windows: usage.windows)
                }
                self?.exportForWidget()
                self?.exportForSketchyBar()
            }
            model.onFollowChange = { [weak self] in
                self?.exportForWidget()
                self?.exportForSketchyBar()
            }
        }
        menuBar.onSketchyBarChange = { [weak self] in
            guard let self else { return }
            sketchyBar.installIcons(enabled: menuBar.sketchyBarEnabled)
            exportForSketchyBar()
        }
        sketchyBar.installIcons(enabled: menuBar.sketchyBarEnabled)
        menuBar.onColorChange = { [weak self] in
            self?.exportForWidget()
        }
        menuBar.onThemeChange = { [weak self] in
            WindowRouter.shared.applyTheme()
            self?.exportForWidget()
        }
        updater.notify = { [alertCenter] title, body in
            alertCenter.notifyAboutUpdate(title: title, body: body)
        }
        updater.start()
    }

    /// Le fichier lu par le widget (voir WidgetExporter).
    private func exportForWidget() {
        widgetExporter.scheduleExport(of: services, history: history)
    }

    /// Le fichier lu par SketchyBar, si l'intégration est activée (voir SketchyBarExporter).
    private func exportForSketchyBar() {
        sketchyBar.scheduleExport(of: services, enabled: menuBar.sketchyBarEnabled)
    }

    func connectClaudeAi(sessionKey: String) {
        Task {
            await claudeAccount.connect(sessionKey: sessionKey)
            claude.refreshNow()
        }
    }

    func disconnectClaudeAi() {
        Task {
            await claudeAccount.disconnect()
            claude.refreshNow()
        }
    }

    /// Le compte connecté dans Pulse pour cette IA (pas pour Claude, qui a le sien).
    func account(for service: AiService) -> ServiceAccount? {
        switch service {
        case .chatGpt: chatgptAccount
        case .gemini: geminiAccount
        case .copilot: copilotAccount
        case .claude: nil
        }
    }

    func model(for service: AiService) -> UsageModel {
        switch service {
        case .claude: claude
        case .chatGpt: chatgpt
        case .gemini: gemini
        case .copilot: copilot
        }
    }

    /// Range le secret du compte dans le Trousseau, puis actualise l'IA.
    func connectAccount(_ service: AiService, secret: String) {
        guard let account = account(for: service) else { return }
        Task {
            await account.connect(secret)
            model(for: service).refreshNow()
        }
    }

    func disconnectAccount(_ service: AiService) {
        guard let account = account(for: service) else { return }
        Task {
            await account.disconnect()
            model(for: service).refreshNow()
        }
    }

    /// Connexion Google pour Gemini, dans le navigateur.
    func signInWithGoogle() {
        Task {
            // AppModel vit aussi longtemps que l'app : pas besoin de « weak ».
            await googleSignIn.start { refreshToken in
                self.connectAccount(.gemini, secret: refreshToken)
            }
        }
    }
}

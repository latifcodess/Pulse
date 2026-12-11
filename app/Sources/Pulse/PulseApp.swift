import AppKit
import SwiftUI

@main
struct PulseApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        // La barre des menus et les fenêtres sont gérées par AppKit
        // (StatusBarController, WindowRouter) : SwiftUI n'a pas de scène à afficher.
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var app: AppModel?
    private var statusBar: StatusBarController?
    private var lockScreen: LockScreenWindow?
    private var launchedAt = Date.now

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Avant toute écriture dans les préférences : nouvelle installation
        // ou mise à jour ? (voir ThemeDefault)
        ThemeDefault.storeIfNeeded()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        launchedAt = .now
        let app = AppModel()
        self.app = app
        WindowRouter.shared.app = app
        statusBar = StatusBarController(app: app)
        lockScreen = LockScreenWindow(app: app)
        // Premier lancement après une mise à jour : le widget reprend le nouveau code.
        WidgetRestart.afterUpdateIfNeeded()
    }

    /// Les liens pulse:// (voir PulseURLCommand) :
    /// - « pulse://ia/claude » (widget) ouvre la fenêtre de Claude ;
    /// - « pulse://show?x=&y= » (SketchyBar) ouvre ou ferme la fenêtre sous ce point.
    func application(_ application: NSApplication, open urls: [URL]) {
        guard let command = urls.lazy.compactMap(PulseURLCommand.init(url:)).first else { return }
        // Lancé par le lien : les éléments de la barre viennent d'apparaître,
        // on leur laisse le temps d'être placés.
        let justLaunched = Date.now.timeIntervalSince(launchedAt) < 2
        Task { @MainActor in
            if justLaunched { try? await Task.sleep(for: .milliseconds(400)) }
            switch command {
            case .showService(let id):
                if let service = app?.services.first(where: { $0.service.storageKey == id })?.service {
                    statusBar?.showDetail(for: service)
                }
            case .togglePanel(let point):
                statusBar?.togglePanel(at: point)
            }
        }
    }
}


import AppKit
import Observation

/// La langue de Pulse : celle de macOS (par défaut), ou l'anglais ou le
/// français, quelle que soit celle du système.
///
/// Pas de traduction maison : on écrit la préférence standard AppleLanguages
/// dans les réglages de l'app (son domaine UserDefaults), et c'est macOS qui
/// choisit la langue du String Catalog au lancement suivant. D'où le
/// redémarrage.
///
/// Le widget n'en profite pas : c'est un autre processus, sandboxé, avec ses
/// propres réglages, et macOS choisit sa langue d'après eux, pas d'après
/// l'App Group. Il suit donc toujours la langue de macOS.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system = ""
    case english = "en"
    case french = "fr"

    var id: Self { self }

    static let defaultsKey = "AppleLanguages"

    /// Chaque langue dans sa propre langue, pour qu'on la reconnaisse même
    /// si l'interface est dans l'autre.
    var title: String {
        switch self {
        case .system: String(localized: "System", comment: "Language setting: follow the macOS language")
        case .english: "English"
        case .french: "Français"
        }
    }

    /// Le choix enregistré dans le domaine de l'app seulement : la valeur
    /// globale de macOS (UserDefaults.object(forKey:) la renverrait aussi)
    /// veut dire « Système ».
    static func stored(in defaults: UserDefaults, domain: String) -> AppLanguage {
        guard let first = (defaults.persistentDomain(forName: domain)?[defaultsKey] as? [String])?.first else {
            return .system
        }
        return allCases.first { $0 != .system && first.hasPrefix($0.rawValue) } ?? .system
    }

    func apply(to defaults: UserDefaults) {
        switch self {
        case .system: defaults.removeObject(forKey: Self.defaultsKey)
        default: defaults.set([rawValue], forKey: Self.defaultsKey)
        }
    }
}

/// Le réglage « Langue / Language » : le choix, et s'il attend un redémarrage.
@MainActor
@Observable
final class LanguageSetting {
    /// La langue avec laquelle Pulse a été lancé.
    let atLaunch: AppLanguage
    var choice: AppLanguage {
        didSet { choice.apply(to: defaults) }
    }
    @ObservationIgnored private let defaults: UserDefaults

    /// Le choix ne s'applique qu'au prochain lancement.
    var needsRestart: Bool { choice != atLaunch }

    init(defaults: UserDefaults = .standard, domain: String = Bundle.main.bundleIdentifier ?? "") {
        self.defaults = defaults
        atLaunch = AppLanguage.stored(in: defaults, domain: domain)
        choice = atLaunch
    }

    /// Relance Pulse proprement : un petit script attend que Pulse soit
    /// fermé (fin normale, réglages enregistrés), puis le rouvre.
    func restart() {
        defaults.synchronize()
        let script = """
            pid="$1"; app="$2"
            tries=0
            while kill -0 "$pid" 2>/dev/null; do
                tries=$((tries + 1))
                if [ "$tries" -gt 150 ]; then exit 1; fi
                /bin/sleep 0.2
            done
            /usr/bin/open "$app"
            """
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        // Le chemin est passé en argument, jamais inséré dans le script.
        process.arguments = ["-c", script, "sh", "\(ProcessInfo.processInfo.processIdentifier)",
                             Bundle.main.bundleURL.path]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            NSApplication.shared.terminate(nil)
        } catch {
            // Sans script, on ne quitte pas : le choix s'appliquera au prochain lancement.
        }
    }
}

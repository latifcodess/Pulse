import Foundation

/// Le thème de départ, écrit une seule fois dans les préférences :
/// - nouvelle installation (aucune préférence de Pulse) : « system », qui suit macOS ;
/// - mise à jour depuis une version sans réglage de thème : « dark », le seul
///   thème de ces versions, pour ne rien changer à leurs utilisateurs.
/// Une fois écrit, le choix ne bouge plus.
enum ThemeDefault {
    static let key = "appearance.theme"

    /// La valeur à écrire, d'après le domaine de Pulse avant ce lancement ;
    /// nil si un thème est déjà enregistré.
    static func valueToStore(in domain: [String: Any]?) -> String? {
        let domain = domain ?? [:]
        guard domain[key] == nil else { return nil }
        return domain.isEmpty ? "system" : "dark"
    }

    /// À appeler au tout début du lancement, avant que Pulse ou AppKit
    /// n'écrivent quoi que ce soit dans les préférences.
    static func storeIfNeeded(in defaults: UserDefaults = .standard, domain: String? = Bundle.main.bundleIdentifier) {
        guard let domain, let value = valueToStore(in: defaults.persistentDomain(forName: domain)) else { return }
        defaults.set(value, forKey: key)
    }
}

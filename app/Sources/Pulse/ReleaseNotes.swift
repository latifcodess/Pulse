import Foundation

/// Les notes des releases GitHub sont en anglais, puis en français sous une
/// ligne « --- » (voir docs/releases/). On affiche la partie dans la langue de
/// l'app ; des notes sans séparateur sont affichées telles quelles.
///
/// Ce fichier ne dépend que de Foundation : il est compilé tel quel dans les tests.
enum ReleaseNotes {
    static func localized(
        _ notes: String, language: String = Bundle.main.preferredLocalizations.first ?? "en"
    ) -> String {
        let lines = notes.replacingOccurrences(of: "\r", with: "").components(separatedBy: "\n")
        guard let separator = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "---" }) else {
            return notes.replacingOccurrences(of: "\r", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        let english = lines[..<separator].joined(separator: "\n")
        let french = lines[(separator + 1)...].joined(separator: "\n")
        let chosen = language.hasPrefix("fr") ? french : english
        return chosen.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

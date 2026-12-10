import Foundation

/// Quelle(s) limite(s) la puce affiche.
enum BarDisplay: String, CaseIterable, Identifiable {
    case first
    case second
    case both

    var id: Self { self }

    var title: String {
        switch self {
        case .first: String(localized: "1st limit")
        case .second: String(localized: "2nd limit")
        case .both: String(localized: "Both")
        }
    }

    /// Les limites à afficher. Sans 2e limite, on se rabat sur la 1re.
    /// Générique pour servir aussi à l'export SketchyBar (et à ses tests).
    func select<Limit>(_ windows: [Limit]) -> [Limit] {
        switch self {
        case .first: Array(windows.prefix(1))
        case .second: windows.count > 1 ? [windows[1]] : Array(windows.prefix(1))
        case .both: Array(windows.prefix(2))
        }
    }
}

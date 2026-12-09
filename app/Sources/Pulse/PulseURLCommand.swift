import CoreGraphics
import Foundation

/// Les commandes reçues par le schéma pulse:// (voir CFBundleURLTypes dans
/// Info.plist). Ce fichier ne dépend que de Foundation : il est testé seul.
enum PulseURLCommand: Equatable {
    /// `pulse://show?x=<X>&y=<Y>` : ouvre ou ferme la fenêtre de Pulse.
    /// X est le centre horizontal de l'icône, Y le bas de la barre, en
    /// coordonnées écran avec l'origine en haut à gauche (comme SketchyBar).
    /// Sans x et y valides : sous l'icône de la barre des menus.
    case togglePanel(at: CGPoint?)
    /// `pulse://ia/claude` : la fenêtre d'une IA (clic sur le widget).
    case showService(id: String)

    init?(url: URL) {
        guard url.scheme?.lowercased() == "pulse" else { return nil }
        switch url.host?.lowercased() {
        case "show":
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            func number(_ name: String) -> Double? {
                guard let text = items.first(where: { $0.name == name })?.value,
                    let value = Double(text), value.isFinite
                else { return nil }
                return value
            }
            if let x = number("x"), let y = number("y") {
                self = .togglePanel(at: CGPoint(x: x, y: y))
            } else {
                self = .togglePanel(at: nil)
            }
        case "ia":
            let id = url.lastPathComponent
            guard !id.isEmpty, id != "/" else { return nil }
            self = .showService(id: id)
        default:
            return nil
        }
    }

    /// Un point « origine en haut à gauche de l'écran principal » converti
    /// vers AppKit, dont l'origine est en bas à gauche de l'écran principal.
    static func appKitPoint(fromTopLeft point: CGPoint, primaryScreenHeight: CGFloat) -> CGPoint {
        CGPoint(x: point.x, y: primaryScreenHeight - point.y)
    }
}

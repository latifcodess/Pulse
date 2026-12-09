import Foundation

/// La langue de l'interface. Les textes viennent de Localizable.xcstrings
/// (anglais, langue de développement, et français) ; macOS choisit selon la
/// langue du système.
enum AppLocale {
    /// Pour les dates et les heures : la langue des textes affichés (pas
    /// forcément celle du système, si elle n'est pas traduite) et la région
    /// de l'utilisateur. Ainsi, « lun. 09:00 » ne se mélange pas à des
    /// textes en anglais.
    static let current: Locale = {
        let language = Bundle.main.preferredLocalizations.first ?? "en"
        guard let region = Locale.current.region?.identifier else { return Locale(identifier: language) }
        return Locale(identifier: "\(language)_\(region)")
    }()
}

/// Les noms de limites envoyés par le cœur Rust (« Session (5 h) »,
/// « Semaine », « Complétions »…). Ils servent aussi de clés (historique,
/// projections, alertes) et restent donc fixes : on les traduit ici, à
/// l'affichage. Un nom inconnu (un modèle Gemini, par exemple) est affiché
/// tel quel.
enum LimitLabel {
    enum Kind: Equatable {
        /// « Session », ou « Session (5 h) » avec sa durée en heures.
        case session(hours: Int?)
        case week
        /// « 30 jours ».
        case days(Int)
        case day
        case month
        case chat
        case completions
        case premiumRequests
        case other(String)
    }

    static func kind(_ raw: String) -> Kind {
        let label = raw.trimmingCharacters(in: .whitespaces)
        switch label {
        case "Session": return .session(hours: nil)
        case "Semaine": return .week
        case "Jour": return .day
        case "Mois": return .month
        case "Chat": return .chat
        case "Complétions": return .completions
        case "Requêtes premium": return .premiumRequests
        default: break
        }
        // « Session (5 h) »
        if label.hasPrefix("Session ("), label.hasSuffix(" h)"),
           let hours = Int(label.dropFirst("Session (".count).dropLast(" h)".count)) {
            return .session(hours: hours)
        }
        // « 30 jours »
        if label.hasSuffix(" jours"), let days = Int(label.dropLast(" jours".count)) {
            return .days(days)
        }
        return .other(label)
    }

    /// Le nom affiché : « Session (5h) » en anglais, « Session (5 h) » en français.
    static func display(_ raw: String) -> String {
        let (first, second) = lines(raw)
        guard let second else { return first }
        return String(localized: "\(first) (\(second))", comment: "Limit name with its duration, e.g. Session (5h)")
    }

    /// Sur deux lignes : (« Session », « 5h »), ou (nom, nil).
    static func lines(_ raw: String) -> (String, String?) {
        switch kind(raw) {
        case .session(let count?):
            return (String(localized: "Session", comment: "Usage limit name"), hoursText(count))
        default:
            return (short(raw), nil)
        }
    }

    /// Sans la durée : « Session (5 h) » → « Session ».
    static func short(_ raw: String) -> String {
        switch kind(raw) {
        case .session: String(localized: "Session", comment: "Usage limit name")
        case .week: String(localized: "Week", comment: "Usage limit name")
        case .days(let days): String(localized: "\(days) days", comment: "Usage limit name, e.g. 30 days")
        case .day: String(localized: "Day", comment: "Usage limit name")
        case .month: String(localized: "Month", comment: "Usage limit name")
        case .chat: String(localized: "Chat", comment: "Copilot quota name")
        case .completions: String(localized: "Completions", comment: "Copilot quota name")
        case .premiumRequests: String(localized: "Premium requests", comment: "Copilot quota name")
        case .other(let label): label
        }
    }

    /// Après le % : « 78% of the 5h session », « 78% de la session 5 h ».
    static func phrase(_ raw: String) -> String {
        switch kind(raw) {
        case .session(let hours?): String(localized: "of the \(hours)h session", comment: "After a percentage: 78% of the 5h session")
        case .session(nil): String(localized: "of the session", comment: "After a percentage: 78% of the session")
        case .week: String(localized: "of the week", comment: "After a percentage: 41% of the week")
        default: display(raw)
        }
    }

    /// « 5h » (anglais), « 5 h » (français).
    static func hoursText(_ hours: Int) -> String {
        String(localized: "\(hours)h", comment: "A duration in hours, e.g. 5h")
    }
}

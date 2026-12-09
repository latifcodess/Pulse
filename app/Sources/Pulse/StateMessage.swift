import PulseCore

/// Le message affiché quand une IA n'a pas de données à jour.
enum StateMessage {
    @MainActor
    static func message(for state: AiState?, service: AiService, refreshInterval: Int) -> (text: String, icon: String)? {
        switch state {
        case nil: (String(localized: "Loading…"), "hourglass")
        case .ok: nil
        case .offline(.some): (String(localized: "Offline: last known values."), "wifi.slash")
        case .offline(nil): (String(localized: "Offline."), "wifi.slash")
        case .notConnected: (service.notConnectedHint, "person.crop.circle.badge.questionmark")
        case .expired: (service.expiredHint, "clock.badge.exclamationmark")
        case .blocked: (String(localized: "Access temporarily blocked. Retrying in \(UsageFormat.interval(refreshInterval))."), "hand.raised")
        case .unavailable: (String(localized: "Data unavailable."), "exclamationmark.triangle")
        }
    }

    /// Le mot court de l'en-tête : « Connecté », « Non connecté »…
    static func status(_ state: AiState?) -> String {
        switch state {
        case nil: String(localized: "Loading…")
        case .ok, .offline(.some): String(localized: "Connected")
        case .offline(nil): String(localized: "Offline")
        case .notConnected: String(localized: "Not connected")
        case .expired: String(localized: "Sign-in expired")
        case .blocked: String(localized: "Access blocked")
        case .unavailable: String(localized: "Data unavailable")
        }
    }
}

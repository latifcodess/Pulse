import Foundation
import SwiftUI

/// Niveau d'alerte d'une limite, selon les seuils choisis (voir Thresholds).
enum UsageLevel {
    case normal
    case warning
    case critical

    /// nil : couleur par défaut du système.
    var color: Color? {
        switch self {
        case .normal: nil
        case .warning: .orange
        case .critical: .red
        }
    }
}

/// Textes affichés (anglais, ou français via Localizable.xcstrings).
enum UsageFormat {
    private static var locale: Locale { AppLocale.current }

    /// « 78% », sans espace, comme dans les maquettes.
    static func percent(_ value: Double) -> String {
        "\(Int(value.rounded()))%"
    }

    /// « Resets at 17:00 · in 2h 15 », avec le jour s'il ne s'agit pas d'aujourd'hui.
    static func reset(_ resetsAt: Int64?, now: Date) -> String {
        guard let resetsAt else { return String(localized: "Reset time unknown") }
        let date = Date(timeIntervalSince1970: TimeInterval(resetsAt))
        let remaining = remaining(date.timeIntervalSince(now))
        let time = hourMinute(date)
        guard Calendar.current.isDate(date, inSameDayAs: now) else {
            let day = date.formatted(.dateTime.weekday(.abbreviated).locale(locale))
            return String(localized: "Resets \(day) at \(time) · \(remaining)", comment: "e.g. Resets Mon at 09:00 · in 2d 3h")
        }
        return String(localized: "usage.resetsAt", defaultValue: "Resets at \(time) · \(remaining)", comment: "e.g. Resets at 17:00 · in 2h 15")
    }

    /// « Limit reached around 15:40 », avec le jour si ce n'est pas aujourd'hui.
    static func projection(_ fullAt: Int64, now: Date) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(fullAt))
        let time = hourMinute(date)
        guard Calendar.current.isDate(date, inSameDayAs: now) else {
            let day = date.formatted(.dateTime.weekday(.abbreviated).locale(locale))
            return String(localized: "Limit reached \(day) around \(time)", comment: "e.g. Limit reached Mon around 15:40")
        }
        return String(localized: "Limit reached around \(time)", comment: "e.g. Limit reached around 15:40")
    }

    /// « 17:00 ».
    static func hourMinute(_ date: Date) -> String {
        date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(locale))
    }

    /// « in 45 min », « in 2h 15 », « in 3d 4h ».
    static func remaining(_ seconds: TimeInterval) -> String {
        guard seconds >= 60 else { return String(localized: "in less than 1 min") }
        let minutes = Int(seconds / 60)
        if minutes < 60 {
            return String(localized: "in \(minutes) min")
        }
        let hours = minutes / 60
        if hours < 24 {
            let rest = minutes % 60
            if rest == 0 { return String(localized: "in \(hours)h", comment: "e.g. in 2h") }
            let padded = String(format: "%02d", rest)
            return String(localized: "in \(hours)h \(padded)", comment: "e.g. in 2h 05 (hours and minutes)")
        }
        let days = hours / 24
        let rest = hours % 24
        if rest == 0 { return String(localized: "in \(days)d", comment: "e.g. in 3d (days)") }
        return String(localized: "in \(days)d \(rest)h", comment: "e.g. in 3d 4h (days and hours)")
    }

    /// « 30 s », « 1 min », « 10 min ».
    static func interval(_ seconds: Int) -> String {
        seconds < 60 ? String(localized: "\(seconds) s", comment: "Seconds") : String(localized: "\(seconds / 60) min", comment: "Minutes")
    }

    static func updated(_ date: Date?, now: Date) -> String {
        guard let date else { return String(localized: "not updated yet") }
        let minutes = Int(now.timeIntervalSince(date) / 60)
        if minutes < 1 {
            return String(localized: "updated just now")
        }
        if minutes < 60 {
            return String(localized: "updated \(minutes) min ago")
        }
        return String(localized: "updated \(minutes / 60)h ago", comment: "e.g. updated 2h ago")
    }
}

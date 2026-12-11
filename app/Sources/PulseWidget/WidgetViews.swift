import AppKit
import SwiftUI
import WidgetKit

// Les widgets de Pulse (maquette design/pulse-maquettes/Widgets.dc.html),
// faits avec les composants partagés de l'app (Shared/UI).

// MARK: - Petit et grand : une IA

struct SingleServiceView: View {
    let entry: PulseEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if let service = entry.service, service.followed {
                if family == .systemLarge {
                    LargeServiceView(service: service, now: entry.date)
                } else {
                    SmallServiceView(service: service, now: entry.date)
                }
            } else {
                NoDataView(serviceID: entry.serviceID, notFollowed: entry.service?.followed == false)
            }
        }
        // Un clic ouvre la fenêtre de l'IA dans la barre des menus.
        .widgetURL(entry.serviceID.map(PulseLink.url(serviceID:)))
    }
}

/// Petit : anneau, %, et la projection ou le reset.
struct SmallServiceView: View {
    let service: WidgetSnapshot.Service
    let now: Date

    var body: some View {
        let stale = service.isStale(at: now)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                LogoBadge(kind: service.logoKind, size: 14)
                Text(service.title)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
            }
            Spacer(minLength: 6)

            if let window = service.nearestWindow {
                HStack(spacing: 12) {
                    ZStack {
                        UsageRing.widget(percent: window.percent, color: WidgetFormat.color(window.percent, service, stale: stale))
                        Text(UsageFormatShort.percent(window.percent))
                            .font(.system(size: 16, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(stale ? PulseTheme.tertiary : PulseTheme.text)
                    }
                    .frame(width: 64, height: 64)
                    let lines = LimitLabel.lines(window.label)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(lines.0)
                        if let second = lines.1 { Text(second) }
                    }
                    .font(.system(size: 11))
                    .foregroundStyle(stale ? PulseTheme.tertiary : PulseTheme.secondary)
                }
                Spacer(minLength: 6)

                if stale {
                    StaleFootnote(updatedAt: service.updatedAt, now: now)
                } else {
                    VStack(alignment: .leading, spacing: 2) {
                        if let fullAt = window.projectedFullAt {
                            Text("Limit around \(ChartFormat.time(fullAt, now: now))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(PulseTheme.warningText)
                        }
                        if let resetsAt = window.resetsAt {
                            Text(WidgetFormat.reset(resetsAt, now: now))
                                .font(.system(size: 11))
                                .foregroundStyle(PulseTheme.secondary)
                        }
                    }
                    .monospacedDigit()
                }
            } else {
                StateMessage(service: service)
                Spacer(minLength: 0)
            }
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(14)
    }
}

/// Grand : gros %, graphique avec la projection en pointillés, puis les limites.
struct LargeServiceView: View {
    let service: WidgetSnapshot.Service
    let now: Date

    var body: some View {
        let stale = service.isStale(at: now)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    LogoBadge(kind: service.logoKind, size: 16)
                    Text(service.title)
                        .font(.system(size: 14, weight: .semibold))
                }
                Spacer()
                Text(WidgetFormat.updated(service.updatedAt, now: now))
                    .font(.system(size: 11))
                    .foregroundStyle(stale ? PulseTheme.warningText : PulseTheme.secondary)
            }

            if let nearest = service.nearestWindow {
                let color = WidgetFormat.color(nearest.percent, service, stale: stale)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(UsageFormatShort.percent(nearest.percent))
                        .font(.system(size: 32, weight: .bold))
                        .kerning(-1)
                        .monospacedDigit()
                        .foregroundStyle(WidgetFormat.textColor(nearest.percent, service, stale: stale))
                    Text(WidgetFormat.limitPhrase(nearest.label))
                        .font(.system(size: 12))
                        .foregroundStyle(PulseTheme.secondary)
                }

                // Le % date de la dernière mesure : le graphique part de là.
                ProjectionChart(
                    samples: (nearest.history ?? []).map { ChartSample(date: $0.date, percent: $0.percent) },
                    now: service.updatedAt ?? now,
                    percent: nearest.percent,
                    resetsAt: nearest.resetsAt,
                    projectedFullAt: stale ? nil : nearest.projectedFullAt,
                    color: color,
                    height: 110,
                    compact: true)

                Spacer(minLength: 0)
                VStack(spacing: 10) {
                    ForEach(Array(service.windows.prefix(3).enumerated()), id: \.offset) { _, window in
                        LargeLimitRow(
                            window: window, isNearest: window.label == nearest.label,
                            service: service, stale: stale, now: now)
                    }
                }
            } else {
                StateMessage(service: service)
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(EdgeInsets(top: 16, leading: 18, bottom: 16, trailing: 18))
    }
}

/// « Session (5 h) · Limite vers 15:32 », ou « Semaine · 41% · Reset lun. 09:00 ».
private struct LargeLimitRow: View {
    let window: WidgetSnapshot.Window
    let isNearest: Bool
    let service: WidgetSnapshot.Service
    let stale: Bool
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(isNearest ? LimitLabel.display(window.label) : "\(LimitLabel.display(window.label)) · \(UsageFormatShort.percent(window.percent))")
                    .fontWeight(.semibold)
                Spacer(minLength: 8)
                if let fullAt = window.projectedFullAt, !stale {
                    Text("Limit around \(ChartFormat.time(fullAt, now: now))")
                        .foregroundStyle(PulseTheme.warningText)
                } else if let resetsAt = window.resetsAt {
                    Text(WidgetFormat.reset(resetsAt, now: now))
                        .foregroundStyle(PulseTheme.secondary)
                }
            }
            .font(.system(size: 12))
            .monospacedDigit()
            .lineLimit(1)
            LimitBar(percent: window.percent, color: WidgetFormat.color(window.percent, service, stale: stale), height: 5)
        }
    }
}

// MARK: - Moyen : les 4 IA

struct AllServicesView: View {
    let entry: PulseEntry

    var body: some View {
        if let services = entry.snapshot?.services, !services.isEmpty {
            VStack(spacing: 9) {
                ForEach(services.prefix(4)) { service in
                    // Chaque ligne ouvre la fenêtre de son IA.
                    Link(destination: PulseLink.url(serviceID: service.id)) {
                        MediumRow(service: service, now: entry.date)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(EdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16))
        } else {
            NoDataView(serviceID: nil, notFollowed: false)
        }
    }
}

/// Logo, nom, projection ou reset, barre et %.
struct MediumRow: View {
    let service: WidgetSnapshot.Service
    let now: Date

    var body: some View {
        let stale = service.followed && service.isStale(at: now)
        let window = service.followed ? service.nearestWindow : nil
        let color = window.map { WidgetFormat.color($0.percent, service, stale: stale) } ?? PulseTheme.disconnected
        HStack(spacing: 10) {
            LogoBadge(kind: service.logoKind, size: 16)
                .opacity(service.followed ? 1 : 0.5)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(service.title)
                        .fontWeight(.semibold)
                        .foregroundStyle(service.followed ? PulseTheme.text : PulseTheme.tertiary)
                    Spacer(minLength: 6)
                    subtitle(window: window, stale: stale)
                }
                .font(.system(size: 12))
                .monospacedDigit()
                .lineLimit(1)
                LimitBar(percent: window?.percent ?? 0, color: color, height: 5)
            }
            Text(window.map { UsageFormatShort.percent($0.percent) } ?? "—")
                .font(.system(size: 13, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(window.map { WidgetFormat.textColor($0.percent, service, stale: stale) } ?? PulseTheme.tertiary)
                .frame(width: 36, alignment: .trailing)
        }
    }

    @ViewBuilder
    private func subtitle(window: WidgetSnapshot.Window?, stale: Bool) -> some View {
        if !service.followed {
            Text(String(localized: "widget.notTracked", defaultValue: "Not tracked", comment: "An AI (feminine in French) not tracked")).foregroundStyle(PulseTheme.tertiary)
        } else if let window {
            if stale {
                Text(WidgetFormat.updated(service.updatedAt, now: now)).foregroundStyle(PulseTheme.secondary)
            } else if let fullAt = window.projectedFullAt {
                Text("Limit around \(ChartFormat.time(fullAt, now: now))").foregroundStyle(PulseTheme.warningText)
            } else if let resetsAt = window.resetsAt {
                Text(WidgetFormat.shortReset(resetsAt, now: now)).foregroundStyle(PulseTheme.secondary)
            }
        } else {
            Text(WidgetFormat.stateText(service.state)).foregroundStyle(PulseTheme.secondary)
        }
    }
}

// MARK: - Éléments

/// « 🕒 Il y a 32 min » : les données ont plus de 15 min.
private struct StaleFootnote: View {
    let updatedAt: Date?
    let now: Date

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "clock")
                .font(.system(size: 10, weight: .semibold))
            Text(WidgetFormat.updated(updatedAt, now: now).capitalizedFirst)
        }
        .font(.system(size: 11))
        .foregroundStyle(PulseTheme.secondary)
    }
}

/// Non connecté, expiré… à la place des limites.
private struct StateMessage: View {
    let service: WidgetSnapshot.Service

    var body: some View {
        Text(WidgetFormat.stateText(service.state))
            .font(.system(size: 12))
            .foregroundStyle(PulseTheme.secondary)
    }
}

/// Aucune donnée : Pulse n'a encore rien écrit, ou l'IA n'est pas suivie.
private struct NoDataView: View {
    let serviceID: String?
    let notFollowed: Bool

    var body: some View {
        VStack(spacing: 8) {
            if let serviceID {
                LogoBadge(kind: WidgetSnapshot.Service.kind(for: serviceID), size: 19)
            }
            Text(notFollowed
                ? String(localized: "This AI isn't tracked in Pulse.")
                : String(localized: "Open Pulse to show your limits."))
                .font(.system(size: 12))
                .foregroundStyle(PulseTheme.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Textes, en français

/// « 78% », comme dans l'app.
enum UsageFormatShort {
    static func percent(_ value: Double) -> String {
        "\(Int(value.rounded()))%"
    }
}

enum WidgetFormat {
    private static var locale: Locale { AppLocale.current }

    /// Bleu, orange ou rouge selon les seuils de l'IA ; gris si périmé.
    static func color(_ percent: Double, _ service: WidgetSnapshot.Service, stale: Bool) -> Color {
        stale ? Color(hex: 0x636366)
            : PulseTheme.levelColor(percent, warning: service.warning, critical: service.critical)
    }

    /// Comme color, pour un texte : orange et rouge plus foncés en thème clair.
    static func textColor(_ percent: Double, _ service: WidgetSnapshot.Service, stale: Bool) -> Color {
        stale ? Color(hex: 0x636366)
            : PulseTheme.levelTextColor(percent, warning: service.warning, critical: service.critical)
    }

    /// « Reset à 17:00 », ou « Reset lun. 09:00 » un autre jour.
    static func reset(_ date: Date, now: Date) -> String {
        Calendar.current.isDate(date, inSameDayAs: now)
            ? String(localized: "Resets at \(ChartFormat.time(date))")
            : String(localized: "Resets \(ChartFormat.dayAndTime(date))")
    }

    /// Plus court, pour le widget moyen : « Reset 18:10 », « Reset demain »,
    /// « Reset lun. », « Reset 1 déc. ».
    static func shortReset(_ date: Date, now: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDate(date, inSameDayAs: now) { return String(localized: "Resets \(ChartFormat.time(date))") }
        if calendar.isDateInTomorrow(date) { return String(localized: "Resets tomorrow") }
        if date.timeIntervalSince(now) < 6 * 86400 { return String(localized: "Resets \(ChartFormat.day(date))") }
        let day = date.formatted(.dateTime.day().month(.abbreviated).locale(locale))
        return String(localized: "Resets \(day)", comment: "Widget: reset on a later date, e.g. Resets Dec 1")
    }

    /// « à l'instant », « il y a 25 min », « il y a 2 h ».
    static func updated(_ date: Date?, now: Date) -> String {
        guard let date else { return String(localized: "not updated yet") }
        let minutes = max(0, Int(now.timeIntervalSince(date) / 60))
        if minutes < 1 { return String(localized: "just now") }
        if minutes < 60 { return String(localized: "\(minutes) min ago") }
        return String(localized: "\(minutes / 60)h ago")
    }

    /// « de la session 5 h », « de la semaine », ou le nom de la limite.
    static func limitPhrase(_ label: String) -> String {
        LimitLabel.phrase(label)
    }

    static func stateText(_ state: WidgetSnapshot.State) -> String {
        switch state {
        case .loading: String(localized: "Loading…")
        case .ok: String(localized: "Data unavailable")
        case .offline: String(localized: "Offline")
        case .notConnected: String(localized: "Not connected")
        case .expired: String(localized: "Sign-in expired")
        case .blocked: String(localized: "Access blocked")
        case .unavailable: String(localized: "Data unavailable")
        }
    }
}

extension String {
    /// « il y a 32 min » → « Il y a 32 min ».
    var capitalizedFirst: String {
        prefix(1).uppercased() + dropFirst()
    }
}

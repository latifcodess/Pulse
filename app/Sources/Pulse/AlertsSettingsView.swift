import PulseCore
import SwiftUI

/// La page Alertes : l'autorisation de macOS, puis la liste des règles.
struct AlertsSettingsPage: View {
    @Bindable var alerts: AlertCenter
    let services: [AiService]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PageTitle(String(localized: "Alerts"))

            SettingsSection(title: String(localized: "Notifications"), padding: EdgeInsets(top: 14, leading: 16, bottom: 4, trailing: 16), spacing: 0) {
                AuthorizationRow(alerts: alerts)
                    .padding(.top, 4)
                SettingsRow(title: String(localized: "Test notification"), subtitle: String(localized: "To see what an alert looks like"), showsDivider: false) {
                    Button("Send") { alerts.sendTest() }
                        .buttonStyle(.pulse)
                        .disabled(!alerts.isAuthorized)
                }
            }

            SettingsSection(title: String(localized: "Rules"), spacing: 10) {
                if alerts.rules.isEmpty {
                    SettingsNote(String(localized: "No alerts."))
                }
                ForEach($alerts.rules, id: \.id) { $rule in
                    AlertRuleCard(rule: $rule, services: services) {
                        withAnimation(.smooth(duration: 0.25)) {
                            alerts.rules.removeAll { $0.id == rule.id }
                        }
                    }
                }
                SettingsNote(String(localized: "Each alert fires only once, then re-arms when the value drops back below the threshold."))
                HStack(spacing: 10) {
                    Menu {
                        Button(String(localized: "Limit above a threshold")) { add(.threshold(windowIndex: 0, percent: 80)) }
                        Button(String(localized: "Available again")) { add(.available(afterPercent: 80)) }
                        Button(String(localized: "Session expired")) { add(.expired) }
                        Button("Limit almost reached (projection)") { add(.projection(minutes: 30)) }
                    } label: {
                        Label("Add an Alert", systemImage: "plus")
                    }
                    .menuStyle(.button)
                    .buttonStyle(.pulsePrimary)
                    .menuIndicator(.hidden)
                    .fixedSize()
                    Button("Restore Default Alerts") { alerts.resetRules() }
                        .buttonStyle(.pulse)
                }
                .padding(.top, 2)
            }
        }
        .task { await alerts.reloadAuthorization() }
    }

    private func add(_ kind: AlertKind) {
        withAnimation(.smooth(duration: 0.25)) { alerts.addRule(kind) }
    }
}

extension AlertCenter {
    var isAuthorized: Bool {
        authorization == .authorized || authorization == .provisional
    }
}

private struct AuthorizationRow: View {
    let alerts: AlertCenter

    var body: some View {
        switch alerts.authorization {
        case .authorized, .provisional, .ephemeral:
            SettingsRow(title: String(localized: "Permission")) {
                HStack(spacing: 6) {
                    StatusDot(color: PulseTheme.connected)
                    Text("Allowed").font(.system(size: 13)).foregroundStyle(PulseTheme.secondary)
                }
            }
        case .denied:
            SettingsRow(title: String(localized: "Permission"), subtitle: String(localized: "Pulse's notifications are turned off in macOS.")) {
                Button("Open System Settings") { alerts.openSystemSettings() }
                    .buttonStyle(.pulse)
            }
        default:
            SettingsRow(title: String(localized: "Permission"), subtitle: String(localized: "macOS hasn't allowed Pulse's notifications yet.")) {
                Button("Allow") {
                    Task { await alerts.requestAuthorizationIfNeeded() }
                }
                .buttonStyle(.pulsePrimary)
            }
        }
    }
}

/// Une règle : interrupteur, type, IA concernée et réglages propres au type.
private struct AlertRuleCard: View {
    @Binding var rule: AlertRule
    let services: [AiService]
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: rule.kind.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(rule.enabled ? PulseTheme.accent : PulseTheme.tertiary)
                    .frame(width: 18)
                Text(rule.kind.title)
                    .font(.system(size: 13, weight: .semibold))
                Spacer(minLength: 8)
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 12))
                        .foregroundStyle(PulseTheme.secondary)
                        .frame(width: 26, height: 26)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Delete This Alert")
                .accessibilityLabel("Delete This Alert")
                PulseSwitch(isOn: $rule.enabled, label: rule.kind.title)
            }

            Group {
                HStack(spacing: 16) {
                    labeled(String(localized: "AI")) {
                        PopupMenu(
                            options: [(AiService?.none, String(localized: "All AIs"))] + services.map { (AiService?.some($0), $0.title) },
                            selection: $rule.service,
                            label: String(localized: "AI"))
                    }
                    if case .threshold = rule.kind {
                        labeled(String(localized: "Limit")) {
                            PopupMenu(
                                options: [(UInt32(0), String(localized: "1st limit")), (1, String(localized: "2nd limit")), (2, String(localized: "3rd limit"))],
                                selection: windowIndex,
                                label: String(localized: "Limit"))
                        }
                    }
                    Spacer(minLength: 0)
                }

                switch rule.kind {
                case .threshold:
                    ThresholdSlider(title: String(localized: "Above"), value: percent, range: 5...100, color: PulseTheme.warning, textColor: PulseTheme.warningLabel)
                case .available:
                    ThresholdSlider(
                        title: String(localized: "If the previous window went over"), value: percent, range: 5...100,
                        color: PulseTheme.normal)
                case .expired:
                    SettingsNote(String(localized: "Clicking the notification opens the AI's settings."))
                case .projection:
                    ThresholdSlider(
                        title: String(localized: "If reached in less than"), value: minutes, range: 5...120,
                        color: PulseTheme.normal, scale: 0...120, unit: "min")
                    SettingsNote(String(localized: "At the current pace of use. Only once per window."))
                }
            }
            .disabled(!rule.enabled)
            .opacity(rule.enabled ? 1 : 0.5)
        }
        .padding(12)
        .background(PulseTheme.overlay(0.03), in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(PulseTheme.cardBorder))
    }

    private func labeled(_ title: String, @ViewBuilder _ content: () -> some View) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(PulseTheme.secondary)
            content()
        }
    }

    /// Le n° de limite d'une règle de seuil.
    private var windowIndex: Binding<UInt32> {
        Binding {
            if case .threshold(let index, _) = rule.kind { index } else { 0 }
        } set: { index in
            if case .threshold(_, let percent) = rule.kind {
                rule.kind = .threshold(windowIndex: index, percent: percent)
            }
        }
    }

    /// Le pourcentage d'une règle de seuil ou « de nouveau disponible ».
    private var percent: Binding<Int> {
        Binding {
            switch rule.kind {
            case .threshold(_, let percent): Int(percent.rounded())
            case .available(let percent): Int(percent.rounded())
            case .expired, .projection: 0
            }
        } set: { value in
            let percent = Double(value)
            switch rule.kind {
            case .threshold(let index, _): rule.kind = .threshold(windowIndex: index, percent: percent)
            case .available: rule.kind = .available(afterPercent: percent)
            case .expired, .projection: break
            }
        }
    }

    /// Le délai d'une règle de projection, en minutes.
    private var minutes: Binding<Int> {
        Binding {
            if case .projection(let minutes) = rule.kind { Int(minutes) } else { 30 }
        } set: { minutes in
            rule.kind = .projection(minutes: UInt32(minutes))
        }
    }
}

extension AlertKind {
    var title: String {
        switch self {
        case .threshold: String(localized: "Limit above a threshold")
        case .available: String(localized: "Available again")
        case .expired: String(localized: "Session expired")
        case .projection: String(localized: "Limit almost reached")
        }
    }

    var symbol: String {
        switch self {
        case .threshold: "gauge.with.dots.needle.67percent"
        case .available: "arrow.counterclockwise.circle"
        case .expired: "clock.badge.exclamationmark"
        case .projection: "chart.line.uptrend.xyaxis"
        }
    }
}

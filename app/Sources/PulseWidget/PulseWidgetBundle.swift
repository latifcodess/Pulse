import SwiftUI
import WidgetKit

/// Les widgets de Pulse : une IA au choix (petit et grand), ou les 4 IA (moyen).
@main
struct PulseWidgetBundle: WidgetBundle {
    var body: some Widget {
        SingleServiceWidget()
        AllServicesWidget()
    }
}

struct SingleServiceWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "PulseSingleService", intent: SelectServiceIntent.self, provider: SingleServiceProvider()) {
            entry in
            SingleServiceView(entry: entry)
                .pulseWidgetStyle()
        }
        .configurationDisplayName("Pulse — one AI")
        .description("An AI's closest limit, with its projection; in large, the chart and all its limits.")
        .supportedFamilies([.systemSmall, .systemLarge])
        // Les marges viennent de la maquette (14 à 18 pt selon la taille).
        .contentMarginsDisabled()
    }
}

struct AllServicesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PulseAllServices", provider: AllServicesProvider()) { entry in
            AllServicesView(entry: entry)
                .pulseWidgetStyle()
        }
        .configurationDisplayName("Pulse — all AIs")
        .description("All 4 AIs at a glance: %, projection or reset.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

extension View {
    /// Le thème choisi dans Pulse (sombre par défaut : fond #1C1C1E, textes
    /// clairs). Appliqué en dernier pour que le fond du widget le suive aussi.
    func pulseWidgetStyle() -> some View {
        foregroundStyle(PulseTheme.text)
            .containerBackground(PulseTheme.background, for: .widget)
            .pulseColorScheme()
    }
}

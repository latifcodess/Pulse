import AppIntents
import WidgetKit

/// L'IA affichée par le petit widget, choisie dans sa configuration.
enum WidgetService: String, AppEnum {
    case claude, chatgpt, gemini, copilot

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "AI"
    static let caseDisplayRepresentations: [WidgetService: DisplayRepresentation] = [
        .claude: "Claude",
        .chatgpt: "ChatGPT",
        .gemini: "Gemini",
        .copilot: "Copilot",
    ]
}

struct SelectServiceIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Choose the AI"
    static let description = IntentDescription("The AI shown in the widget.")

    @Parameter(title: "AI", default: .claude)
    var service: WidgetService

    init() {}

    init(service: WidgetService) {
        self.service = service
    }
}

import Foundation

/// Le fichier lu par le module SketchyBar :
/// ~/Library/Application Support/Pulse/usage.json
///
/// ```json
/// {
///   "schema_version": 1,
///   "updated": "2026-12-08T14:00:00Z",
///   "providers": [
///     { "id": "claude", "name": "Claude", "percent": 72,
///       "resets_at": "2026-12-08T18:00:00Z", "projected_at": "2026-12-08T16:30:00Z" }
///   ]
/// }
/// ```
///
/// Ce fichier ne dépend que de Foundation : il est compilé tel quel dans les tests.
struct SketchyBarUsage: Encodable, Equatable {
    /// Version du format. Augmentée seulement si un champ change de sens ou
    /// disparaît ; un champ ajouté ne la change pas.
    static let schemaVersion = 1

    var updated: Date
    var providers: [Provider]

    private enum CodingKeys: String, CodingKey {
        case schemaVersion = "schema_version"
        case updated, providers
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(Self.schemaVersion, forKey: .schemaVersion)
        try container.encode(updated, forKey: .updated)
        try container.encode(providers, forKey: .providers)
    }

    struct Provider: Encodable, Equatable {
        /// « claude », « chatgpt », « gemini », « copilot ».
        var id: String
        var name: String
        /// % utilisé de la limite la plus proche, entier de 0 à 100.
        var percent: Int
        /// Reset de cette limite, s'il est connu.
        var resetsAt: Date?
        /// Heure à laquelle une limite sera atteinte au rythme actuel, s'il y en a une.
        var projectedAt: Date?

        init(id: String, name: String, percent: Double, resetsAt: Date?, projectedAt: Date?) {
            self.id = id
            self.name = name
            self.percent = Int(min(max(percent, 0), 100).rounded())
            self.resetsAt = resetsAt
            self.projectedAt = projectedAt
        }

        private enum CodingKeys: String, CodingKey {
            case id, name, percent
            case resetsAt = "resets_at"
            case projectedAt = "projected_at"
        }

        /// Les dates inconnues sont écrites `null` (et pas omises), comme le
        /// demande le contrat avec SketchyBar.
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(id, forKey: .id)
            try container.encode(name, forKey: .name)
            try container.encode(percent, forKey: .percent)
            try container.encode(resetsAt, forKey: .resetsAt)
            try container.encode(projectedAt, forKey: .projectedAt)
        }
    }

    /// Le JSON du fichier : dates ISO 8601 en UTC (« 2026-12-08T14:00:00Z »).
    func jsonData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self)
    }
}

import Foundation

/// Le fichier lu par le module SketchyBar :
/// ~/Library/Application Support/Pulse/usage.json
///
/// ```json
/// {
///   "schema_version": 2,
///   "updated": "2026-12-08T14:00:00Z",
///   "providers": [
///     { "id": "claude", "name": "Claude", "percent": 0,
///       "resets_at": "2026-12-08T18:00:00Z", "projected_at": null,
///       "limits": [
///         { "id": "five_hour", "name": "5h", "percent": 0, "resets_at": "2026-12-08T18:00:00Z" },
///         { "id": "weekly", "name": "Weekly", "percent": 64, "resets_at": "2026-12-11T09:00:00Z" }
///       ] }
///   ]
/// }
/// ```
///
/// Ce fichier ne dépend que de Foundation (avec BarDisplay et LimitLabel) :
/// il est compilé tel quel dans les tests.
struct SketchyBarUsage: Encodable, Equatable {
    /// Version du format. Augmentée seulement si un champ change de sens ou
    /// disparaît ; un champ ajouté ne la change pas.
    /// 2 : `percent` est la limite affichée par Pulse dans sa barre des menus
    /// (avant : la plus proche de son plafond) ; ajout de `limits`.
    static let schemaVersion = 2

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

    /// Une limite telle que le cœur la donne : son nom (« Session (5 h) »,
    /// « Semaine »…), son % utilisé et son reset.
    struct RawLimit: Equatable {
        var label: String
        var percent: Double
        var resetsAt: Date?
    }

    struct Limit: Encodable, Equatable {
        /// Identifiant stable : « five_hour », « weekly », « chat »… (voir LimitLabel.stableID).
        var id: String
        /// Nom court en anglais : « 5h », « Weekly »…
        var name: String
        /// % utilisé, entier de 0 à 100.
        var percent: Int
        var resetsAt: Date?

        init(_ raw: RawLimit) {
            id = LimitLabel.stableID(raw.label)
            name = LimitLabel.englishName(raw.label)
            percent = SketchyBarUsage.clampedPercent(raw.percent)
            resetsAt = raw.resetsAt
        }

        private enum CodingKeys: String, CodingKey {
            case id, name, percent
            case resetsAt = "resets_at"
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(id, forKey: .id)
            try container.encode(name, forKey: .name)
            try container.encode(percent, forKey: .percent)
            try container.encode(resetsAt, forKey: .resetsAt)
        }
    }

    struct Provider: Encodable, Equatable {
        /// « claude », « chatgpt », « gemini », « copilot ».
        var id: String
        var name: String
        /// % utilisé de la limite principale, celle que Pulse affiche dans sa
        /// barre des menus, entier de 0 à 100.
        var percent: Int
        /// Reset de cette limite, s'il est connu.
        var resetsAt: Date?
        /// Heure à laquelle une limite sera atteinte au rythme actuel, s'il y en a une.
        var projectedAt: Date?
        /// Toutes les limites, dans l'ordre du service.
        var limits: [Limit]

        init(id: String, name: String, percent: Double, resetsAt: Date?, projectedAt: Date?, limits: [Limit] = []) {
            self.id = id
            self.name = name
            self.percent = SketchyBarUsage.clampedPercent(percent)
            self.resetsAt = resetsAt
            self.projectedAt = projectedAt
            self.limits = limits
        }

        /// Le provider d'après les limites du service et le réglage « Valeur
        /// dans la barre » de Pulse. La limite principale est celle de la
        /// puce ; avec « Les deux », la plus haute des deux, comme la couleur
        /// de la puce. Sans limite connue : nil.
        init?(id: String, name: String, limits: [RawLimit], display: BarDisplay, projectedAt: Date?) {
            guard let primary = display.select(limits).max(by: { $0.percent < $1.percent }) else { return nil }
            self.init(id: id, name: name, percent: primary.percent, resetsAt: primary.resetsAt,
                      projectedAt: projectedAt, limits: limits.map(Limit.init))
        }

        private enum CodingKeys: String, CodingKey {
            case id, name, percent, limits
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
            try container.encode(limits, forKey: .limits)
        }
    }

    static func clampedPercent(_ percent: Double) -> Int {
        Int(min(max(percent, 0), 100).rounded())
    }

    /// Le JSON du fichier : dates ISO 8601 en UTC (« 2026-12-08T14:00:00Z »).
    func jsonData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self)
    }
}

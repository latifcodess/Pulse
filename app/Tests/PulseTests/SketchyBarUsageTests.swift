import XCTest

/// Le format de ~/Library/Application Support/Pulse/usage.json, lu par SketchyBar.
final class SketchyBarUsageTests: XCTestCase {
    private func date(_ iso: String) -> Date {
        ISO8601DateFormatter().date(from: iso)!
    }

    private func json(_ usage: SketchyBarUsage) throws -> [String: Any] {
        let object = try JSONSerialization.jsonObject(with: usage.jsonData())
        return try XCTUnwrap(object as? [String: Any])
    }

    func testFormatMatchesTheSketchyBarContract() throws {
        let usage = SketchyBarUsage(
            updated: date("2026-12-08T14:00:00Z"),
            providers: [
                .init(id: "claude", name: "Claude", percent: 72,
                      resetsAt: date("2026-12-08T18:00:00Z"), projectedAt: date("2026-12-08T16:30:00Z")),
                .init(id: "chatgpt", name: "ChatGPT", percent: 15, resetsAt: nil, projectedAt: nil),
            ])

        let root = try json(usage)
        XCTAssertEqual(Set(root.keys), ["schema_version", "updated", "providers"])
        XCTAssertEqual(root["schema_version"] as? Int, 2)
        XCTAssertEqual(root["updated"] as? String, "2026-12-08T14:00:00Z")

        let providers = try XCTUnwrap(root["providers"] as? [[String: Any]])
        XCTAssertEqual(providers.count, 2)

        let claude = providers[0]
        XCTAssertEqual(Set(claude.keys), ["id", "name", "percent", "resets_at", "projected_at", "limits"])
        XCTAssertEqual(claude["id"] as? String, "claude")
        XCTAssertEqual(claude["name"] as? String, "Claude")
        XCTAssertEqual(claude["percent"] as? Int, 72)
        XCTAssertEqual(claude["resets_at"] as? String, "2026-12-08T18:00:00Z")
        XCTAssertEqual(claude["projected_at"] as? String, "2026-12-08T16:30:00Z")

        // Les dates inconnues sont présentes, à null.
        let chatgpt = providers[1]
        XCTAssertEqual(Set(chatgpt.keys), ["id", "name", "percent", "resets_at", "projected_at", "limits"])
        XCTAssertTrue(chatgpt["resets_at"] is NSNull)
        XCTAssertTrue(chatgpt["projected_at"] is NSNull)
    }

    func testPercentIsAnIntegerBetween0And100() throws {
        let usage = SketchyBarUsage(
            updated: date("2026-12-08T14:00:00Z"),
            providers: [
                .init(id: "a", name: "A", percent: 71.6, resetsAt: nil, projectedAt: nil),
                .init(id: "b", name: "B", percent: 104.2, resetsAt: nil, projectedAt: nil),
                .init(id: "c", name: "C", percent: -3, resetsAt: nil, projectedAt: nil),
            ])
        let providers = try XCTUnwrap(try json(usage)["providers"] as? [[String: Any]])
        XCTAssertEqual(providers.map { $0["percent"] as? Int }, [72, 100, 0])
    }

    func testNoProvidersStillWritesAValidFile() throws {
        let root = try json(SketchyBarUsage(updated: date("2026-12-08T14:00:00Z"), providers: []))
        XCTAssertEqual((root["providers"] as? [Any])?.count, 0)
    }

    // MARK: - Limite principale

    /// Claude juste après le reset de la session de 5 h : 0 % sur 5 h, 64 %
    /// sur la semaine.
    private let claudeAfterReset: [SketchyBarUsage.RawLimit] = [
        .init(label: "Session (5 h)", percent: 0, resetsAt: ISO8601DateFormatter().date(from: "2026-12-08T18:00:00Z")),
        .init(label: "Semaine", percent: 64, resetsAt: ISO8601DateFormatter().date(from: "2026-12-11T09:00:00Z")),
    ]

    private func claude(_ display: BarDisplay) throws -> SketchyBarUsage.Provider {
        try XCTUnwrap(SketchyBarUsage.Provider(
            id: "claude", name: "Claude", limits: claudeAfterReset, display: display, projectedAt: nil))
    }

    /// Après un reset, `percent` reste sur la limite de la puce (la 1re par
    /// défaut), pas sur la plus haute.
    func testPrimaryLimitStaysOnTheMenuBarLimitAfterAReset() throws {
        let provider = try claude(.first)
        XCTAssertEqual(provider.percent, 0)
        XCTAssertEqual(provider.resetsAt, date("2026-12-08T18:00:00Z"))
    }

    func testPrimaryLimitFollowsTheMenuBarSetting() throws {
        let second = try claude(.second)
        XCTAssertEqual(second.percent, 64)
        XCTAssertEqual(second.resetsAt, date("2026-12-11T09:00:00Z"))
        // « Les deux » : la plus haute des deux, comme la couleur de la puce.
        XCTAssertEqual(try claude(.both).percent, 64)
    }

    func testSecondLimitFallsBackToTheFirstWhenThereIsOnlyOne() throws {
        let provider = try XCTUnwrap(SketchyBarUsage.Provider(
            id: "copilot", name: "Copilot", limits: [.init(label: "Chat", percent: 12, resetsAt: nil)],
            display: .second, projectedAt: nil))
        XCTAssertEqual(provider.percent, 12)
    }

    func testNoLimitGivesNoProvider() {
        XCTAssertNil(SketchyBarUsage.Provider(id: "gemini", name: "Gemini", limits: [], display: .first, projectedAt: nil))
    }

    func testLimitsHaveStableIDsAndEnglishNames() throws {
        let usage = SketchyBarUsage(updated: date("2026-12-08T14:00:00Z"), providers: [try claude(.first)])
        let provider = try XCTUnwrap((try json(usage)["providers"] as? [[String: Any]])?.first)
        let limits = try XCTUnwrap(provider["limits"] as? [[String: Any]])
        XCTAssertEqual(limits.map { $0["id"] as? String }, ["five_hour", "weekly"])
        XCTAssertEqual(limits.map { $0["name"] as? String }, ["5h", "Weekly"])
        XCTAssertEqual(limits.map { $0["percent"] as? Int }, [0, 64])
        XCTAssertEqual(limits.map { $0["resets_at"] as? String }, ["2026-12-08T18:00:00Z", "2026-12-11T09:00:00Z"])
        XCTAssertEqual(Set(limits[0].keys), ["id", "name", "percent", "resets_at"])
    }

    func testStableIDsForEveryKnownLimit() {
        let ids = ["Session (5 h)", "Session (3 h)", "Session", "Semaine", "30 jours", "Jour", "Mois",
                   "Chat", "Complétions", "Requêtes premium", "2.5 Pro"].map(LimitLabel.stableID)
        XCTAssertEqual(ids, ["five_hour", "3_hour", "session", "weekly", "30_day", "daily", "monthly",
                             "chat", "completions", "premium_requests", "2_5_pro"])
    }
}

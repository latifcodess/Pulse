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
        XCTAssertEqual(root["schema_version"] as? Int, 1)
        XCTAssertEqual(root["updated"] as? String, "2026-12-08T14:00:00Z")

        let providers = try XCTUnwrap(root["providers"] as? [[String: Any]])
        XCTAssertEqual(providers.count, 2)

        let claude = providers[0]
        XCTAssertEqual(Set(claude.keys), ["id", "name", "percent", "resets_at", "projected_at"])
        XCTAssertEqual(claude["id"] as? String, "claude")
        XCTAssertEqual(claude["name"] as? String, "Claude")
        XCTAssertEqual(claude["percent"] as? Int, 72)
        XCTAssertEqual(claude["resets_at"] as? String, "2026-12-08T18:00:00Z")
        XCTAssertEqual(claude["projected_at"] as? String, "2026-12-08T16:30:00Z")

        // Les dates inconnues sont présentes, à null.
        let chatgpt = providers[1]
        XCTAssertEqual(Set(chatgpt.keys), ["id", "name", "percent", "resets_at", "projected_at"])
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
}

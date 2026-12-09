import XCTest

/// Les noms de limites du cœur Rust (en français, et clés d'historique),
/// traduits à l'affichage. Les tests tournent sans catalogue : ils voient
/// l'anglais, la langue de développement.
final class LimitLabelTests: XCTestCase {
    func testRecognizesEveryCoreLabel() {
        XCTAssertEqual(LimitLabel.kind("Session"), .session(hours: nil))
        XCTAssertEqual(LimitLabel.kind("Session (5 h)"), .session(hours: 5))
        XCTAssertEqual(LimitLabel.kind("Semaine"), .week)
        XCTAssertEqual(LimitLabel.kind("30 jours"), .days(30))
        XCTAssertEqual(LimitLabel.kind("Jour"), .day)
        XCTAssertEqual(LimitLabel.kind("Mois"), .month)
        XCTAssertEqual(LimitLabel.kind("Chat"), .chat)
        XCTAssertEqual(LimitLabel.kind("Complétions"), .completions)
        XCTAssertEqual(LimitLabel.kind("Requêtes premium"), .premiumRequests)
        // Un modèle Gemini : affiché tel quel.
        XCTAssertEqual(LimitLabel.kind("2.5 Pro"), .other("2.5 Pro"))
        XCTAssertEqual(LimitLabel.kind("Session (x h)"), .other("Session (x h)"))
    }

    func testEnglishDisplay() {
        XCTAssertEqual(LimitLabel.display("Session (5 h)"), "Session (5h)")
        XCTAssertEqual(LimitLabel.display("Semaine"), "Week")
        XCTAssertEqual(LimitLabel.display("Requêtes premium"), "Premium requests")
        XCTAssertEqual(LimitLabel.display("2.5 Pro"), "2.5 Pro")
        XCTAssertEqual(LimitLabel.short("Session (5 h)"), "Session")
        XCTAssertEqual(LimitLabel.lines("Session (5 h)").0, "Session")
        XCTAssertEqual(LimitLabel.lines("Session (5 h)").1, "5h")
        XCTAssertNil(LimitLabel.lines("Semaine").1)
        XCTAssertEqual(LimitLabel.phrase("Session (5 h)"), "of the 5h session")
        XCTAssertEqual(LimitLabel.phrase("Semaine"), "of the week")
        XCTAssertEqual(LimitLabel.phrase("Chat"), "Chat")
    }
}

import XCTest

/// Les notes de version bilingues (anglais, « --- », français).
final class ReleaseNotesTests: XCTestCase {
    private let notes = "- New thing.\r\n- Fix.\r\n\r\n---\r\n\r\n- Nouveauté.\r\n- Correctif.\r\n"

    func testPicksTheAppLanguage() {
        XCTAssertEqual(ReleaseNotes.localized(notes, language: "en"), "- New thing.\n- Fix.")
        XCTAssertEqual(ReleaseNotes.localized(notes, language: "fr"), "- Nouveauté.\n- Correctif.")
        XCTAssertEqual(ReleaseNotes.localized(notes, language: "fr-CH"), "- Nouveauté.\n- Correctif.")
        // Une langue non traduite : l'anglais.
        XCTAssertEqual(ReleaseNotes.localized(notes, language: "de"), "- New thing.\n- Fix.")
    }

    func testNotesWithoutSeparatorAreShownAsIs() {
        XCTAssertEqual(ReleaseNotes.localized("- Seulement en français.\r\n", language: "en"), "- Seulement en français.")
        XCTAssertEqual(ReleaseNotes.localized("", language: "fr"), "")
    }
}

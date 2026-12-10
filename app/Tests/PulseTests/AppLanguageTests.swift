import XCTest

/// Le réglage « Langue / Language » : la préférence AppleLanguages dans le
/// domaine de l'app, lue et écrite ici dans un domaine de test.
@MainActor
final class AppLanguageTests: XCTestCase {
    private let domain = "ch.latifcodess.pulse.tests.language"
    private var defaults: UserDefaults!

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: domain)
        defaults.removePersistentDomain(forName: domain)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: domain)
    }

    private var stored: [String]? {
        defaults.persistentDomain(forName: domain)?["AppleLanguages"] as? [String]
    }

    func testWithoutPreferenceTheLanguageIsSystem() {
        XCTAssertEqual(AppLanguage.stored(in: defaults, domain: domain), .system)
    }

    func testChoosingALanguageWritesAppleLanguages() {
        let setting = LanguageSetting(defaults: defaults, domain: domain)
        setting.choice = .english
        XCTAssertEqual(stored, ["en"])
        setting.choice = .french
        XCTAssertEqual(stored, ["fr"])
        XCTAssertEqual(AppLanguage.stored(in: defaults, domain: domain), .french)
    }

    func testChoosingSystemRemovesTheKey() {
        let setting = LanguageSetting(defaults: defaults, domain: domain)
        setting.choice = .french
        setting.choice = .system
        XCTAssertNil(stored)
    }

    func testRegionalVariantsAreRecognized() {
        defaults.set(["fr-CH"], forKey: "AppleLanguages")
        XCTAssertEqual(AppLanguage.stored(in: defaults, domain: domain), .french)
        defaults.set(["de"], forKey: "AppleLanguages")
        XCTAssertEqual(AppLanguage.stored(in: defaults, domain: domain), .system)
    }

    func testRestartIsNeededOnlyWhenTheChoiceDiffersFromLaunch() {
        defaults.set(["en"], forKey: "AppleLanguages")
        let setting = LanguageSetting(defaults: defaults, domain: domain)
        XCTAssertEqual(setting.atLaunch, .english)
        XCTAssertFalse(setting.needsRestart)
        setting.choice = .french
        XCTAssertTrue(setting.needsRestart)
        setting.choice = .english
        XCTAssertFalse(setting.needsRestart)
    }
}

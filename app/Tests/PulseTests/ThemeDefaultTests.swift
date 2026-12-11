import XCTest

final class ThemeDefaultTests: XCTestCase {
    func testNewInstallFollowsTheSystem() {
        XCTAssertEqual(ThemeDefault.valueToStore(in: nil), "system")
        XCTAssertEqual(ThemeDefault.valueToStore(in: [:]), "system")
    }

    func testUpdateFromAnOlderVersionKeepsDark() {
        XCTAssertEqual(ThemeDefault.valueToStore(in: ["widget.lastLaunchedBuilds": ["7"]]), "dark")
        XCTAssertEqual(ThemeDefault.valueToStore(in: ["NSStatusItem VisibleCC pulse.main": true]), "dark")
    }

    func testAStoredThemeIsNeverChanged() {
        XCTAssertNil(ThemeDefault.valueToStore(in: ["appearance.theme": "light"]))
        XCTAssertNil(ThemeDefault.valueToStore(in: ["appearance.theme": "dark", "settingsTab": "general"]))
    }

    func testStoreIfNeededWritesOnce() throws {
        let suite = "ch.latifcodess.pulse.tests.theme"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }

        ThemeDefault.storeIfNeeded(in: defaults, domain: suite)
        XCTAssertEqual(defaults.string(forKey: ThemeDefault.key), "system")

        // Les lancements suivants (le domaine n'est plus vide) gardent le choix.
        defaults.set("light", forKey: ThemeDefault.key)
        ThemeDefault.storeIfNeeded(in: defaults, domain: suite)
        XCTAssertEqual(defaults.string(forKey: ThemeDefault.key), "light")
    }
}

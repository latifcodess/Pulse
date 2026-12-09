import CoreGraphics
import XCTest

/// Les liens pulse:// : pulse://show (SketchyBar) et pulse://ia/<id> (widget).
final class PulseURLCommandTests: XCTestCase {
    private func command(_ text: String) -> PulseURLCommand? {
        URL(string: text).flatMap(PulseURLCommand.init(url:))
    }

    func testShowWithPosition() {
        XCTAssertEqual(command("pulse://show?x=1200&y=40"), .togglePanel(at: CGPoint(x: 1200, y: 40)))
        XCTAssertEqual(command("pulse://show?y=32.5&x=860.25"), .togglePanel(at: CGPoint(x: 860.25, y: 32.5)))
    }

    func testShowWithoutAValidPositionUsesTheMenuBarIcon() {
        XCTAssertEqual(command("pulse://show"), .togglePanel(at: nil))
        XCTAssertEqual(command("pulse://show?x=1200"), .togglePanel(at: nil))
        XCTAssertEqual(command("pulse://show?x=abc&y=40"), .togglePanel(at: nil))
        XCTAssertEqual(command("pulse://show?x=nan&y=40"), .togglePanel(at: nil))
    }

    func testWidgetLink() {
        XCTAssertEqual(command("pulse://ia/claude"), .showService(id: "claude"))
        XCTAssertNil(command("pulse://ia/"))
    }

    func testOtherLinksAreIgnored() {
        XCTAssertNil(command("pulse://settings"))
        XCTAssertNil(command("https://show?x=1&y=2"))
    }

    func testTopLeftCoordinatesAreConvertedToAppKit() {
        // Écran principal de 982 pt de haut : y = 40 depuis le haut → 942 depuis le bas.
        let point = PulseURLCommand.appKitPoint(fromTopLeft: CGPoint(x: 1200, y: 40), primaryScreenHeight: 982)
        XCTAssertEqual(point, CGPoint(x: 1200, y: 942))
    }
}

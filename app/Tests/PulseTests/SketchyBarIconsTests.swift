import AppKit
import XCTest

/// Les logos de ~/Library/Application Support/Pulse/icons/, lus par SketchyBar.
@MainActor
final class SketchyBarIconsTests: XCTestCase {
    private var directory: URL!
    private let orange = NSColor(srgbRed: 0xF0 / 255, green: 0xA4 / 255, blue: 0x87 / 255, alpha: 1)

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("PulseIconsTests-\(UUID().uuidString)")
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
    }

    private var logos: [SketchyBarIcons.Logo] {
        [
            .init(id: "claude", image: ServiceLogo.image(.claude, size: 32), color: orange),
            .init(id: "gemini", image: ServiceLogo.image(.gemini, size: 32), color: .blue),
        ]
    }

    private func bitmap(_ name: String) throws -> NSBitmapImageRep {
        let data = try Data(contentsOf: directory.appendingPathComponent(name))
        return try XCTUnwrap(NSBitmapImageRep(data: data))
    }

    /// Les pixels visibles (alpha > 0) : [(x, y, couleur)].
    private func visiblePixels(_ rep: NSBitmapImageRep) -> [(Int, Int, NSColor)] {
        var pixels: [(Int, Int, NSColor)] = []
        for y in 0..<rep.pixelsHigh {
            for x in 0..<rep.pixelsWide {
                if let color = rep.colorAt(x: x, y: y), color.alphaComponent > 0 {
                    pixels.append((x, y, color))
                }
            }
        }
        return pixels
    }

    func testWritesEveryFileAt32PixelsWithATransparentMargin() throws {
        XCTAssertTrue(try SketchyBarIcons.install(logos, version: "1.0 (1)", in: directory))

        for name in ["claude.png", "claude-white.png", "gemini.png", "gemini-white.png", "pulse.png"] {
            let rep = try bitmap(name)
            XCTAssertEqual(rep.pixelsWide, 32, name)
            XCTAssertEqual(rep.pixelsHigh, 32, name)
            XCTAssertTrue(rep.hasAlpha, name)

            let visible = visiblePixels(rep)
            XCTAssertFalse(visible.isEmpty, "\(name) est vide")
            // Rien dans la marge de 3 px.
            for (x, y, _) in visible {
                XCTAssertTrue((3..<29).contains(x) && (3..<29).contains(y), "\(name) : pixel (\(x), \(y)) dans la marge")
            }
        }
    }

    func testColorAndWhiteVariants() throws {
        try SketchyBarIcons.install(logos, version: "1.0 (1)", in: directory)

        // Les pixels pleins (sans anticrénelage) ont la couleur demandée, en
        // octets bruts : c'est ce que SketchyBar affiche.
        func opaquePixels(_ name: String) throws -> [[Int]] {
            let rep = try bitmap(name)
            var pixels: [[Int]] = []
            for y in 0..<rep.pixelsHigh {
                for x in 0..<rep.pixelsWide {
                    var raw = [Int](repeating: 0, count: 4)
                    rep.getPixel(&raw, atX: x, y: y)
                    if raw[3] == 255 { pixels.append(Array(raw[0..<3])) }
                }
            }
            return pixels
        }
        let colored = try opaquePixels("claude.png")
        XCTAssertFalse(colored.isEmpty)
        for rgb in colored {
            XCTAssertEqual(rgb, [0xF0, 0xA4, 0x87])
        }
        let white = try opaquePixels("claude-white.png")
        XCTAssertFalse(white.isEmpty)
        for rgb in white {
            XCTAssertEqual(rgb, [255, 255, 255])
        }
    }

    func testRewritesOnlyWhenAFileIsMissingOrTheVersionChanged() throws {
        XCTAssertTrue(try SketchyBarIcons.install(logos, version: "1.0 (1)", in: directory))
        // Même version, tout est là : rien n'est réécrit.
        XCTAssertFalse(try SketchyBarIcons.install(logos, version: "1.0 (1)", in: directory))

        // Un fichier manquant : tout est réécrit.
        try FileManager.default.removeItem(at: directory.appendingPathComponent("gemini-white.png"))
        XCTAssertTrue(try SketchyBarIcons.install(logos, version: "1.0 (1)", in: directory))
        XCTAssertTrue(FileManager.default.fileExists(atPath: directory.appendingPathComponent("gemini-white.png").path))

        // Nouvelle version de l'app : tout est réécrit.
        XCTAssertTrue(try SketchyBarIcons.install(logos, version: "1.1 (2)", in: directory))
        XCTAssertFalse(try SketchyBarIcons.install(logos, version: "1.1 (2)", in: directory))
    }

    func testFileNames() {
        XCTAssertEqual(
            SketchyBarIcons.fileNames(for: ["claude", "chatgpt"]),
            ["claude.png", "claude-white.png", "chatgpt.png", "chatgpt-white.png", "pulse.png"])
    }
}

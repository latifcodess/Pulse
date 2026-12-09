import AppKit

/// Les logos écrits pour SketchyBar dans ~/Library/Application Support/Pulse/icons/ :
///
/// - `<id>.png` pour chaque IA, dans la couleur que Pulse donne à son logo ;
/// - `<id>-white.png`, le même en blanc ;
/// - `pulse.png`, le tracé de pouls de Pulse avec le dégradé de son icône.
///
/// 32 × 32 px, fond transparent, 3 px de marge autour du logo. Les fichiers ne
/// sont réécrits que s'il en manque un ou si la version de l'app a changé
/// (version notée dans le fichier `.version` du dossier).
///
/// Ce fichier ne dépend que d'AppKit : il est compilé tel quel dans les tests.
@MainActor
enum SketchyBarIcons {
    static let pixelSize = 32
    static let margin: CGFloat = 3
    static let versionFileName = ".version"

    /// Le logo d'une IA et sa couleur.
    struct Logo {
        /// « claude », « chatgpt », « gemini », « copilot » : le même `id` que dans usage.json.
        let id: String
        let image: NSImage
        let color: NSColor
    }

    enum RenderError: Error {
        case bitmap, png
    }

    static var directoryURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Pulse/icons")
    }

    /// Les fichiers attendus dans le dossier pour ces IA.
    static func fileNames(for ids: [String]) -> [String] {
        ids.flatMap { ["\($0).png", "\($0)-white.png"] } + ["pulse.png"]
    }

    /// Vrai s'il manque un fichier ou si les logos viennent d'une autre version.
    static func needsWrite(fileNames: [String], in directory: URL, version: String) -> Bool {
        let versionURL = directory.appendingPathComponent(versionFileName)
        guard let written = try? String(contentsOf: versionURL, encoding: .utf8), written == version else {
            return true
        }
        return fileNames.contains { !FileManager.default.fileExists(atPath: directory.appendingPathComponent($0).path) }
    }

    /// Écrit tous les logos s'il le faut. Renvoie vrai s'ils ont été (ré)écrits.
    @discardableResult
    static func install(_ logos: [Logo], version: String, in directory: URL = directoryURL) throws -> Bool {
        let names = fileNames(for: logos.map(\.id))
        guard needsWrite(fileNames: names, in: directory, version: version) else { return false }

        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for logo in logos {
            try png(logo.image, color: logo.color)
                .write(to: directory.appendingPathComponent("\(logo.id).png"), options: .atomic)
            try png(logo.image, color: .white)
                .write(to: directory.appendingPathComponent("\(logo.id)-white.png"), options: .atomic)
        }
        try pulsePNG().write(to: directory.appendingPathComponent("pulse.png"), options: .atomic)
        // En dernier : si une écriture échoue, la version n'est pas notée et
        // tout est réécrit au prochain lancement.
        try Data(version.utf8).write(to: directory.appendingPathComponent(versionFileName), options: .atomic)
        return true
    }

    /// Le logo, recoloré d'une seule couleur (sa forme, sans fond).
    static func png(_ image: NSImage, color: NSColor) throws -> Data {
        try render { context, rect in
            image.draw(in: rect)
            // .sourceIn : la couleur ne remplit que les pixels du logo.
            context.setBlendMode(.sourceIn)
            context.setFillColor(color.cgColor)
            context.fill(CGRect(x: 0, y: 0, width: pixelSize, height: pixelSize))
        }
    }

    /// Le tracé de Pulse (PulseGlyph : « M2 12h4l3-8 4 16 3-8h6 » dans un carré
    /// de 24, trait de 2,4), avec le dégradé cyan → rose de l'icône de l'app.
    static func pulsePNG() throws -> Data {
        try render { context, rect in
            // PulseGlyph a l'axe y vers le bas ; le bitmap, vers le haut.
            let points = [(2.0, 12.0), (6, 12), (9, 4), (13, 20), (16, 12), (22, 12)].map {
                CGPoint(x: rect.minX + $0.0 / 24 * rect.width, y: rect.maxY - $0.1 / 24 * rect.height)
            }
            let line = CGMutablePath()
            line.addLines(between: points)
            let stroke = line.copy(
                strokingWithWidth: 2.4 / 24 * rect.width, lineCap: .round, lineJoin: .round, miterLimit: 10)
            context.addPath(stroke)
            context.clip()
            let gradient = CGGradient(
                colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                colors: [
                    NSColor(srgbRed: 0.35, green: 0.92, blue: 1, alpha: 1).cgColor,
                    NSColor(srgbRed: 1, green: 0.38, blue: 0.62, alpha: 1).cgColor,
                ] as CFArray,
                locations: [0, 1])
            if let gradient {
                context.drawLinearGradient(
                    gradient, start: CGPoint(x: rect.minX, y: rect.midY), end: CGPoint(x: rect.maxX, y: rect.midY),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
        }
    }

    /// Un PNG de 32 × 32 px transparent, en sRGB (les couleurs de Pulse telles
    /// quelles) ; `draw` reçoit le carré du logo, marge déduite.
    private static func render(_ draw: (CGContext, CGRect) -> Void) throws -> Data {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: nil, width: pixelSize, height: pixelSize, bitsPerComponent: 8, bytesPerRow: 0,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { throw RenderError.bitmap }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        let side = CGFloat(pixelSize)
        draw(context, CGRect(x: 0, y: 0, width: side, height: side).insetBy(dx: margin, dy: margin))
        NSGraphicsContext.restoreGraphicsState()

        guard let image = context.makeImage() else { throw RenderError.bitmap }
        guard let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
        else { throw RenderError.png }
        return data
    }
}

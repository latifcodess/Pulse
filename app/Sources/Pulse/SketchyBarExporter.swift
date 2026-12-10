import AppKit
import OSLog
import PulseCore
import SwiftUI

/// Intégration SketchyBar : après chaque actualisation, écrit
/// ~/Library/Application Support/Pulse/usage.json (voir SketchyBarUsage), puis
/// lance « sketchybar --trigger pulse_update » pour un affichage immédiat.
/// Au lancement, écrit aussi les logos de ~/Library/Application Support/Pulse/icons/.
///
/// Ne fait rien si l'option est désactivée. Pulse n'est pas sandboxé : il peut
/// écrire dans ce dossier et lancer sketchybar.
@MainActor
final class SketchyBarExporter {
    /// Où Homebrew installe sketchybar (Apple Silicon, puis Intel).
    private nonisolated static let binaryCandidates = ["/opt/homebrew/bin/sketchybar", "/usr/local/bin/sketchybar"]

    static var fileURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/Pulse/usage.json")
    }

    /// Le binaire de sketchybar, s'il est installé.
    nonisolated static var binary: URL? {
        binaryCandidates.first { FileManager.default.isExecutableFile(atPath: $0) }.map(URL.init(fileURLWithPath:))
    }

    nonisolated static var isInstalled: Bool { binary != nil }

    private static let logger = Logger(subsystem: "ch.latifcodess.pulse", category: "sketchybar")
    private var pending: Task<Void, Never>?
    /// Une erreur d'écriture n'est journalisée qu'une fois, pas à chaque actualisation.
    private var loggedWriteError = false

    /// Écrit les logos lus par SketchyBar (voir SketchyBarIcons), s'il en
    /// manque ou si l'app a changé de version. Ne fait rien si l'option est désactivée.
    func installIcons(enabled: Bool) {
        guard enabled else { return }
        let services: [AiService] = [.claude, .chatGpt, .gemini, .copilot]
        let logos = services.map { service in
            SketchyBarIcons.Logo(
                id: service.storageKey,
                image: ServiceLogo.image(service.logoKind, size: CGFloat(SketchyBarIcons.pixelSize)),
                color: NSColor(service.logoKind.ink))
        }
        let info = Bundle.main.infoDictionary
        let version = "\(info?["CFBundleShortVersionString"] as? String ?? "?") (\(info?["CFBundleVersion"] as? String ?? "?"))"
        do {
            if try SketchyBarIcons.install(logos, version: version) {
                Self.logger.info("Logos SketchyBar écrits (\(version, privacy: .public))")
            }
        } catch {
            Self.logger.error("Logos SketchyBar non écrits : \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Les IA s'actualisent souvent presque en même temps : on attend un
    /// court instant pour n'écrire (et ne prévenir SketchyBar) qu'une fois.
    func scheduleExport(of models: [UsageModel], enabled: Bool) {
        pending?.cancel()
        guard enabled else { return }
        pending = Task {
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            export(Self.usage(from: models))
        }
    }

    /// Les IA suivies dont le % est connu (les champs `percent` et `name` sont
    /// obligatoires pour SketchyBar). `percent` suit la puce de Pulse : le
    /// réglage « Valeur dans la barre » de chaque IA.
    static func usage(from models: [UsageModel], now: Date = .now) -> SketchyBarUsage {
        let providers = models.compactMap { model -> SketchyBarUsage.Provider? in
            guard model.isEnabled else { return nil }
            let limits = model.windows.map {
                SketchyBarUsage.RawLimit(
                    label: $0.label, percent: $0.percent,
                    resetsAt: $0.resetsAt.map { Date(timeIntervalSince1970: TimeInterval($0)) })
            }
            return SketchyBarUsage.Provider(
                id: model.service.storageKey,
                name: model.service.title,
                limits: limits,
                display: model.settings.display,
                projectedAt: model.earliestProjection)
        }
        return SketchyBarUsage(updated: now, providers: providers)
    }

    private func export(_ usage: SketchyBarUsage) {
        do {
            let url = Self.fileURL
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            // .atomic : écrit dans un fichier temporaire, puis le renomme. SketchyBar
            // ne lit donc jamais un fichier à moitié écrit.
            try usage.jsonData().write(to: url, options: .atomic)
            loggedWriteError = false
        } catch {
            if !loggedWriteError {
                Self.logger.error("usage.json non écrit : \(error.localizedDescription, privacy: .public)")
                loggedWriteError = true
            }
            return
        }
        trigger()
    }

    /// « sketchybar --trigger pulse_update », sans attendre la fin. Sans
    /// sketchybar installé, ne fait rien (et ne journalise rien).
    private func trigger() {
        guard let binary = Self.binary else { return }
        Task.detached(priority: .utility) {
            let process = Process()
            process.executableURL = binary
            process.arguments = ["--trigger", "pulse_update"]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            try? process.run()
            process.waitUntilExit()
        }
    }
}

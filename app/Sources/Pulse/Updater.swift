import AppKit
import Darwin
import Foundation
import Observation
import OSLog
import PulseCore

/// Les mises à jour de Pulse.
///
/// Le cœur Rust cherche la dernière release GitHub, télécharge le DMG et
/// vérifie son empreinte. Ici, on monte le DMG, on contrôle l'app qu'il
/// contient, on l'échange avec l'app actuelle, puis on relance Pulse.
@MainActor
@Observable
final class Updater {
    enum Phase {
        case idle
        case checking
        case upToDate
        case available(UpdateInfo)
        case downloading(UpdateInfo)
        case installing
        case failed(String)
    }

    private(set) var phase: Phase = .idle
    /// Heure de la dernière recherche réussie.
    private(set) var lastCheck: Date?
    /// La dernière nouvelle version trouvée, gardée pendant le téléchargement.
    private(set) var foundUpdate: UpdateInfo?
    /// Demande d'ouverture de la fenêtre de mise à jour. Les vues de la barre
    /// des menus l'observent et ouvrent la fenêtre.
    private(set) var windowRequest: UUID?

    /// Recherche automatique : au lancement de Pulse, puis une fois par jour.
    var automaticChecks: Bool {
        didSet { UserDefaults.standard.set(automaticChecks, forKey: Self.automaticKey) }
    }

    let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    /// Pour l'affichage seulement : la version et le numéro de build,
    /// « 0.4.1 (8) ». Les comparaisons de versions utilisent currentVersion.
    let displayVersion: String = {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
        guard let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String, !build.isEmpty else { return version }
        return "\(version) (\(build))"
    }()

    /// Envoie une notification (titre, texte). Branché par AppModel.
    @ObservationIgnored var notify: ((_ title: String, _ body: String) -> Void)?

    private static let automaticKey = "updates.automatic"
    private static let notifiedVersionKey = "updates.notifiedVersion"
    /// Version que l'utilisateur a choisi d'ignorer : pas de fenêtre au lancement.
    private static let skippedVersionKey = "updates.skippedVersion"
    /// Argument de lancement ajouté par le script de relance, après une mise à jour.
    private static let updatedFlag = "--updated"
    /// Début du nom des copies de travail, posées à côté de l'app.
    private nonisolated static let stagingPrefix = ".Pulse-update-"
    private nonisolated static let logger = Logger(subsystem: "ch.latifcodess.pulse", category: "updates")

    init() {
        automaticChecks = UserDefaults.standard.object(forKey: Self.automaticKey) as? Bool ?? true
    }

    /// À appeler une fois au lancement, quand `notify` est branché.
    func start() {
        if CommandLine.arguments.contains(Self.updatedFlag) {
            Self.logger.notice("Mise à jour installée : version \(self.currentVersion, privacy: .public)")
            notify?(String(localized: "Pulse was updated"), String(localized: "Version \(currentVersion) is installed."))
        }
        Task.detached(priority: .background) { Self.removeLeftovers() }
        Task { await automaticLoop() }
    }

    var availableUpdate: UpdateInfo? {
        if case .available(let info) = phase { info } else { nil }
    }

    /// Une recherche, un téléchargement ou une installation est en cours.
    var isBusy: Bool {
        switch phase {
        case .checking, .downloading, .installing: true
        default: false
        }
    }

    func showWindow() {
        windowRequest = UUID()
    }

    /// « Ignorer cette version » : plus de fenêtre au lancement pour elle.
    /// Elle reste proposée dans les réglages.
    func skip(_ info: UpdateInfo) {
        UserDefaults.standard.set(info.version, forKey: Self.skippedVersionKey)
    }

    // MARK: - Recherche

    /// Pourquoi une recherche a lieu.
    enum CheckReason {
        /// Au lancement de Pulse : une nouvelle version ouvre la fenêtre.
        case launch
        /// Recherche quotidienne : une nouvelle version donne une notification.
        case daily
        /// Bouton « Rechercher » : le résultat est toujours affiché.
        case user
    }

    /// Renvoie faux si GitHub n'a pas pu être joint (pas de réseau).
    @discardableResult
    func check(_ reason: CheckReason) async -> Bool {
        guard !isBusy else { return true }
        let previous = phase
        phase = .checking
        let version = currentVersion
        let result = await Task.detached(priority: .utility) { checkForUpdate(currentVersion: version) }.value

        switch result {
        case .upToDate:
            lastCheck = .now
            foundUpdate = nil
            phase = .upToDate
        case .available(let info):
            lastCheck = .now
            foundUpdate = info
            phase = .available(info)
            switch reason {
            case .launch:
                if UserDefaults.standard.string(forKey: Self.skippedVersionKey) != info.version {
                    showWindow()
                }
            case .daily:
                notifyOnce(about: info)
            case .user:
                break
            }
        case .failed(let failure):
            Self.logger.notice("Recherche de mise à jour : \(String(describing: failure), privacy: .public)")
            // Une recherche automatique qui échoue reste discrète : l'affichage
            // ne change pas (une mise à jour déjà trouvée reste proposée).
            phase = reason == .user ? .failed(Self.message(for: failure)) : previous
            return failure != .offline
        }
        return true
    }

    private func automaticLoop() async {
        // Au lancement, surtout à l'ouverture de session, le réseau n'est pas
        // toujours prêt : on réessaie toutes les 30 s pendant 5 min.
        try? await Task.sleep(for: .seconds(3))
        if automaticChecks {
            for _ in 0..<10 {
                if await check(.launch) { break }
                try? await Task.sleep(for: .seconds(30))
            }
        }
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(24 * 3600))
            if automaticChecks {
                await check(.daily)
            }
        }
    }

    /// Une seule notification par version trouvée.
    private func notifyOnce(about info: UpdateInfo) {
        guard UserDefaults.standard.string(forKey: Self.notifiedVersionKey) != info.version else { return }
        UserDefaults.standard.set(info.version, forKey: Self.notifiedVersionKey)
        notify?(String(localized: "Pulse \(info.version) is available"), String(localized: "Click to install it."))
    }

    // MARK: - Installation

    func install(_ info: UpdateInfo) async {
        // Un deuxième clic pendant le téléchargement ne relance rien.
        guard !isBusy else { return }
        phase = .downloading(info)
        let directory = Self.downloadDirectory.path
        let outcome = await Task.detached(priority: .userInitiated) {
            downloadUpdate(info: info, directory: directory)
        }.value

        switch outcome {
        case .failed(let reason):
            phase = .failed(Self.message(for: reason))
        case .downloaded(let path):
            await installDownloaded(dmg: URL(fileURLWithPath: path), version: info.version)
        }
    }

    /// Installe un DMG déjà téléchargé et vérifié, puis relance Pulse.
    private func installDownloaded(dmg: URL, version: String) async {
        phase = .installing
        let target = Bundle.main.bundleURL
        let result = await Task.detached(priority: .userInitiated) {
            Self.replaceApp(at: target, withAppIn: dmg, version: version)
        }.value

        switch result {
        case .success(let oldApp):
            try? FileManager.default.removeItem(at: dmg)
            relaunch(app: target, removing: oldApp)
        case .failure(let error):
            Self.logger.error("Installation : \(error.message, privacy: .public)")
            if error.manualInstall {
                // L'utilisateur glisse lui-même la nouvelle version dans Applications.
                NSWorkspace.shared.open(dmg)
            } else {
                try? FileManager.default.removeItem(at: dmg)
            }
            phase = .failed(error.message)
        }
    }

    private struct InstallError: Error {
        let message: String
        /// Vrai : l'image disque est saine, on l'ouvre pour une installation à la main.
        let manualInstall: Bool

        static func manual(_ message: String) -> InstallError {
            InstallError(message: message, manualInstall: true)
        }

        static func invalid(_ message: String) -> InstallError {
            InstallError(message: message, manualInstall: false)
        }
    }

    private static var downloadDirectory: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ch.latifcodess.pulse/Updates", isDirectory: true)
    }

    /// Monte le DMG, contrôle l'app qu'il contient, la copie à côté de l'app
    /// actuelle, puis échange les deux. Renvoie l'emplacement où se trouve
    /// désormais l'ancienne version, à supprimer une fois Pulse fermé.
    private nonisolated static func replaceApp(
        at target: URL, withAppIn dmg: URL, version: String
    ) -> Result<URL, InstallError> {
        let files = FileManager.default
        let parent = target.deletingLastPathComponent()
        guard files.isWritableFile(atPath: parent.path) else {
            return .failure(.manual(
                String(localized: "Pulse can't replace itself in this folder. Drag the new version to Applications.")))
        }

        let mountPoint = files.temporaryDirectory
            .appendingPathComponent("Pulse-update-\(UUID().uuidString)", isDirectory: true)
        guard (try? files.createDirectory(at: mountPoint, withIntermediateDirectories: true)) != nil,
            run("/usr/bin/hdiutil", ["attach", dmg.path, "-nobrowse", "-readonly", "-noautoopen",
                                      "-mountpoint", mountPoint.path]) == 0
        else {
            _ = rmdir(mountPoint.path)
            return .failure(.invalid(String(localized: "Couldn't open the downloaded disk image.")))
        }
        defer {
            _ = run("/usr/bin/hdiutil", ["detach", mountPoint.path, "-force"])
            // rmdir ne supprime qu'un dossier vide : sans risque si le volume
            // est encore monté.
            _ = rmdir(mountPoint.path)
        }

        let newApp = mountPoint.appendingPathComponent("Pulse.app")
        if let problem = validationProblem(of: newApp, version: version) {
            return .failure(.invalid(problem))
        }

        let staged = parent.appendingPathComponent("\(stagingPrefix)\(UUID().uuidString).app")
        guard run("/usr/bin/ditto", [newApp.path, staged.path]) == 0 else {
            try? files.removeItem(at: staged)
            return .failure(.manual(
                String(localized: "Couldn't copy the new version next to the old one. Drag it to Applications.")))
        }
        // Échange atomique des deux dossiers : à tout instant, une app complète
        // se trouve à l'emplacement de Pulse.
        guard renamex_np(staged.path, target.path, UInt32(RENAME_SWAP)) == 0 else {
            let code = errno
            logger.error("Échange des deux versions refusé : errno \(code)")
            try? files.removeItem(at: staged)
            return .failure(.manual(
                String(localized: "macOS refused to replace Pulse. Drag the new version to Applications.")))
        }
        // `staged` contient maintenant l'ancienne version.
        return .success(staged)
    }

    /// L'app de la mise à jour doit être Pulse, dans la version annoncée,
    /// intacte, et capable de tourner sur ce Mac. Renvoie le problème trouvé.
    private nonisolated static func validationProblem(of app: URL, version: String) -> String? {
        guard let bundle = Bundle(url: app),
            let ownIdentifier = Bundle.main.bundleIdentifier,
            bundle.bundleIdentifier == ownIdentifier,
            bundle.infoDictionary?["CFBundleShortVersionString"] as? String == version
        else {
            return String(localized: "The update doesn't contain Pulse \(version).")
        }
        guard run("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path]) == 0 else {
            return String(localized: "The app in the update is damaged.")
        }
        guard bundle.executableArchitectures?.contains(where: { $0.intValue == ownArchitecture }) == true else {
            return String(localized: "This update isn't compatible with this Mac's processor.")
        }
        if let minimum = bundle.infoDictionary?["LSMinimumSystemVersion"] as? String,
            let required = systemVersion(minimum),
            !ProcessInfo.processInfo.isOperatingSystemAtLeast(required)
        {
            return String(localized: "This update requires macOS \(minimum) or later.")
        }
        return nil
    }

    #if arch(arm64)
        private nonisolated static let ownArchitecture = NSBundleExecutableArchitectureARM64
    #else
        private nonisolated static let ownArchitecture = NSBundleExecutableArchitectureX86_64
    #endif

    /// « 15.0 » → version 15.0.0. nil si le texte n'est pas un numéro de version.
    private nonisolated static func systemVersion(_ text: String) -> OperatingSystemVersion? {
        let numbers = text.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard (1...3).contains(numbers.count), !numbers.contains(nil) else { return nil }
        let parts = numbers.compactMap { $0 } + [0, 0]
        return OperatingSystemVersion(majorVersion: parts[0], minorVersion: parts[1], patchVersion: parts[2])
    }

    /// Lance un petit script qui attend la fermeture de Pulse, supprime
    /// l'ancienne version, puis ouvre la nouvelle. Ensuite, quitte Pulse.
    private func relaunch(app: URL, removing oldApp: URL) {
        let script = """
            pid="$1"; app="$2"; old="$3"
            tries=0
            while kill -0 "$pid" 2>/dev/null; do
                tries=$((tries + 1))
                if [ "$tries" -gt 150 ]; then kill -9 "$pid" 2>/dev/null; fi
                /bin/sleep 0.2
            done
            /bin/rm -rf "$old"
            /usr/bin/open -n "$app" --args \(Self.updatedFlag)
            """
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        // Les chemins sont passés en arguments, jamais insérés dans le script.
        process.arguments = ["-c", script, "sh", "\(ProcessInfo.processInfo.processIdentifier)",
                             app.path, oldApp.path]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            NSApplication.shared.terminate(nil)
        } catch {
            // La nouvelle version est déjà en place : elle servira au prochain lancement.
            Self.logger.error("Relance impossible : \(error.localizedDescription, privacy: .public)")
            phase = .failed(String(localized: "The update is installed. Quit and reopen Pulse to use it."))
        }
    }

    /// Supprime les copies de travail qu'une mise à jour interrompue aurait
    /// laissées à côté de l'app.
    private nonisolated static func removeLeftovers() {
        let parent = Bundle.main.bundleURL.deletingLastPathComponent()
        let names = (try? FileManager.default.contentsOfDirectory(atPath: parent.path)) ?? []
        for name in names where name.hasPrefix(stagingPrefix) && name.hasSuffix(".app") {
            try? FileManager.default.removeItem(at: parent.appendingPathComponent(name))
        }
    }

    /// Lance une commande et attend son code de sortie.
    private nonisolated static func run(_ path: String, _ arguments: [String]) -> Int32 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return -1
        }
        process.waitUntilExit()
        return process.terminationStatus
    }

    private static func message(for reason: UpdateFailure) -> String {
        switch reason {
        case .offline: String(localized: "No Internet connection.")
        case .noRelease: String(localized: "No version published yet.")
        case .rateLimited: String(localized: "GitHub is rate-limiting requests. Try again in an hour.")
        case .invalidRelease: String(localized: "The published version is incomplete (missing DMG or checksum).")
        case .checksumMismatch: String(localized: "The downloaded file is corrupted: it was deleted.")
        case .writeFailed: String(localized: "Couldn't save the downloaded file.")
        case .unavailable: String(localized: "GitHub isn't responding properly. Try again later.")
        }
    }
}

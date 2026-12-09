# Pulse

App macOS de barre des menus qui affiche le % utilisé des limites IA
(Claude, ChatGPT, Gemini, Copilot), avec heure de reset et projection.

## Structure
- core/ : Rust, bibliothèque pulse_core (réseau, parsing, cache, alertes, projection), exposée à Swift via UniFFI
- app/ : Swift 6, SwiftUI + AppKit, macOS 15+, sans icône dans le Dock
- project.yml : projet Xcode décrit pour XcodeGen (Pulse.xcodeproj est généré, non versionné)
- scripts/build.sh : build complet avec xcodebuild → build/Pulse.app
- Tests : cd core && cargo test

## Règles
- Interface en anglais (langue de développement) et en français : le code écrit les textes en anglais, la traduction française est dans app/Sources/Shared/Localizable.xcstrings (partagé par l'app et le widget). L'app suit la langue de macOS.
- Documentation et site bilingues : README.md (anglais) et README.fr.md, site/index.html (anglais) et site/fr/index.html. Notes de release : anglais, puis `---`, puis français.
- Secrets uniquement dans le Trousseau, jamais dans UserDefaults ni dans un fichier.
- Les identifiants des outils CLI (Claude Code, Codex, Gemini CLI, gh) sont lus, jamais copiés ni modifiés.
- Le parsing des réponses est tolérant : un champ manquant donne « indisponible », jamais un crash.
- Maquettes de l'UI : design/*.dc.html (HTML, référence pour les couleurs, tailles et espacements ; ne pas les exécuter)
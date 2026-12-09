import AppKit
import PulseCore
import SwiftUI

/// Ce que l'interface affiche pour chaque service.
extension AiService {
    var title: String {
        switch self {
        case .claude: "Claude"
        case .chatGpt: "ChatGPT"
        case .gemini: "Gemini"
        case .copilot: "Copilot"
        }
    }

    /// Le logo, en image « template » colorée par le système ou par SwiftUI.
    func logo(size: CGFloat = 16) -> NSImage {
        switch self {
        case .claude: ServiceLogo.image(.claude, size: size)
        case .chatGpt: ServiceLogo.image(.chatGpt, size: size)
        case .gemini: ServiceLogo.image(.gemini, size: size)
        case .copilot: ServiceLogo.image(.copilot, size: size)
        }
    }

    var tint: Color {
        switch self {
        case .claude: .orange
        case .chatGpt: .green
        case .gemini: .blue
        case .copilot: .purple
        }
    }

    @MainActor
    var notConnectedHint: String {
        if self != .claude, ConnectionMethod.current(for: self) == .account {
            return String(localized: "Not connected. Connect your \(accountNameInSentence) in Settings.")
        }
        switch self {
        case .claude: return String(localized: "Not connected. Choose a connection method in Settings.")
        case .chatGpt: return String(localized: "Codex isn't signed in. Run “codex login” in Terminal, or connect your account in Settings.")
        case .copilot: return String(localized: "GitHub CLI isn't signed in. Run “gh auth login” in Terminal, or connect your account in Settings.")
        case .gemini: return String(localized: "Gemini CLI isn't signed in. Run “gemini” in Terminal, or connect your account in Settings.")
        }
    }

    @MainActor
    var expiredHint: String {
        if self != .claude, ConnectionMethod.current(for: self) == .account {
            return String(localized: "Your sign-in expired. Reconnect your \(accountNameInSentence) in Settings.")
        }
        switch self {
        case .claude:
            switch ClaudeAuthMethod.current {
            case .claudeCode: return String(localized: "Claude Code's token expired. Open Claude Code to renew it.")
            case .claudeAi: return String(localized: "Your claude.ai session expired. Sign in again in Settings.")
            }
        case .chatGpt: return String(localized: "Codex's token expired. Open Codex to renew it.")
        case .copilot: return String(localized: "GitHub CLI's token is no longer accepted. Run “gh auth login” in Terminal.")
        case .gemini: return String(localized: "Gemini CLI's sign-in is no longer accepted. Run “gemini” again to sign back in.")
        }
    }
}

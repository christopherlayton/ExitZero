import AppKit
import SwiftUI

/// The app's settings, kept in UserDefaults (so `@AppStorage` views and, from Step 15, the
/// Settings window share them).
enum Preferences {
    static let soundsEnabled = "soundsEnabled"
    static let codeFontSize = "codeFontSize"
    static let lessonFontSize = "lessonFontSize"
    static let animatedBackground = "animatedBackground"
    /// Custom shell paths, set in Settings. Empty means `ShellKind.defaultPath`.
    static let bashPath = "shellPath.bash"
    static let bash3Path = "shellPath.bash3"
    static let zshPath = "shellPath.zsh"
    static let hasSeenOnboarding = "hasSeenOnboarding"

    static let codeFontRange: ClosedRange<Double> = 10...22
    static let lessonFontRange: ClosedRange<Double> = 11...22
    static let defaultCodeFontSize = 13.0
    static let defaultLessonFontSize = 13.0

    static func pathKey(for shell: ShellKind) -> String {
        switch shell {
        case .bash: bashPath
        case .bash3: bash3Path
        case .zsh: zshPath
        }
    }

    /// The shell Settings chose, or nil for the usual one. Read by the engine and the terminal
    /// when they start a run.
    nonisolated static func customShellPath(for shell: ShellKind) -> String? {
        let key: String = switch shell {
        case .bash: "shellPath.bash"
        case .bash3: "shellPath.bash3"
        case .zsh: "shellPath.zsh"
        }
        let value = UserDefaults.standard.string(forKey: key)?.trimmingCharacters(in: .whitespaces) ?? ""
        return value.isEmpty ? nil : value
    }

    static func register() {
        UserDefaults.standard.register(defaults: [
            soundsEnabled: true,
            codeFontSize: defaultCodeFontSize,
            lessonFontSize: defaultLessonFontSize,
            animatedBackground: true,
        ])
    }

}

// MARK: - Text sizes

private struct CodeFontSizeKey: EnvironmentKey {
    static let defaultValue: CGFloat = Preferences.defaultCodeFontSize
}

private struct LessonFontSizeKey: EnvironmentKey {
    static let defaultValue: CGFloat = Preferences.defaultLessonFontSize
}

extension EnvironmentValues {
    /// Point size for code: the editor, the terminal output and code blocks.
    var codeFontSize: CGFloat {
        get { self[CodeFontSizeKey.self] }
        set { self[CodeFontSizeKey.self] = newValue }
    }

    /// Point size for lesson text.
    var lessonFontSize: CGFloat {
        get { self[LessonFontSizeKey.self] }
        set { self[LessonFontSizeKey.self] = newValue }
    }
}

extension Theme {
    static func code(_ size: CGFloat) -> Font { .system(size: size, design: .monospaced) }
}

// MARK: - Sounds

/// Short sound cues: a check passed or failed, a Long Haul step cleared, a level cleared, a
/// badge, a promotion, and Campfire answers. They use the system's own alert sounds, quietly, and
/// can be switched off in Settings.
@MainActor
enum SoundEffects {
    enum Cue {
        case checkPassed, checkFailed, stepCleared, levelCleared, badge, promotion, reviewRight, reviewWrong

        var soundName: String {
            switch self {
            case .checkPassed: "Glass"
            case .checkFailed: "Bottle"
            case .stepCleared: "Pop"
            case .levelCleared: "Hero"
            case .badge: "Purr"
            case .promotion: "Submarine"
            case .reviewRight: "Tink"
            case .reviewWrong: "Bottle"
            }
        }

        var volume: Float {
            switch self {
            case .levelCleared, .promotion: 0.5
            default: 0.35
            }
        }
    }

    private static var cache: [String: NSSound] = [:]

    static func play(_ cue: Cue) {
        guard UserDefaults.standard.bool(forKey: Preferences.soundsEnabled) else { return }
        let name = cue.soundName
        let sound = cache[name] ?? NSSound(named: NSSound.Name(name))
        guard let sound else { return }
        cache[name] = sound
        sound.stop()
        sound.volume = cue.volume
        sound.play()
    }
}

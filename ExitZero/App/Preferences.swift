import AppKit
import SwiftUI

/// The app's settings, kept in UserDefaults (so `@AppStorage` views and, from Step 15, the
/// Settings window share them).
enum Preferences {
    static let soundsEnabled = "soundsEnabled"
    static let codeFontSize = "codeFontSize"
    static let lessonFontSize = "lessonFontSize"
    static let animatedBackground = "animatedBackground"
    // Custom shell paths (Bash 5, Bash 3.2, zsh) arrive with the Settings window in Step 15;
    // until then `ShellKind.defaultPath` is used.
    static let hasSeenOnboarding = "hasSeenOnboarding"

    static let codeFontRange: ClosedRange<Double> = 10...22
    static let lessonFontRange: ClosedRange<Double> = 11...22
    static let defaultCodeFontSize = 13.0
    static let defaultLessonFontSize = 13.0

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

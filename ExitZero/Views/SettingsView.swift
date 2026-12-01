import SwiftUI

/// Settings (⌘,): sounds and motion, text sizes, shell paths, and the systems check.
struct SettingsView: View {
    @Environment(GameModel.self) private var model

    var body: some View {
        TabView {
            GeneralSettings()
                .tabItem { Label("General", systemImage: "gearshape") }
            TextSettings()
                .tabItem { Label("Text", systemImage: "textformat.size") }
            ShellSettings()
                .tabItem { Label("Shells", systemImage: "terminal") }
            SystemsSettings(engine: model.engine, engineError: model.engineError)
                .tabItem { Label("Systems Check", systemImage: "stethoscope") }
        }
        .frame(width: 520)
        .padding(20)
    }
}

private struct GeneralSettings: View {
    @AppStorage(Preferences.soundsEnabled) private var soundsEnabled = true
    @AppStorage(Preferences.animatedBackground) private var animatedBackground = true
    @AppStorage(Preferences.hasSeenOnboarding) private var hasSeenOnboarding = false

    var body: some View {
        Form {
            Toggle("Play sounds", isOn: $soundsEnabled)
            Text("Short cues when a check passes or fails, a step or stop is cleared, and for badges and promotions.")
                .font(.caption).foregroundStyle(.secondary)
            Toggle("Animate the sky", isOn: $animatedBackground)
            Text("The sky also stays still when Reduce Motion is on in System Settings.")
                .font(.caption).foregroundStyle(.secondary)
            Button("Show the Welcome Tour Next Time") { hasSeenOnboarding = false }
                .disabled(!hasSeenOnboarding)
        }
    }
}

private struct TextSettings: View {
    @AppStorage(Preferences.codeFontSize) private var codeFontSize = Preferences.defaultCodeFontSize
    @AppStorage(Preferences.lessonFontSize) private var lessonFontSize = Preferences.defaultLessonFontSize

    var body: some View {
        Form {
            LabeledContent("Code: \(Int(codeFontSize)) pt") {
                Slider(value: $codeFontSize, in: Preferences.codeFontRange, step: 1)
                    .accessibilityLabel("Code text size")
            }
            Text("echo \"Hello, road\"").font(Theme.code(codeFontSize))
            LabeledContent("Lessons: \(Int(lessonFontSize)) pt") {
                Slider(value: $lessonFontSize, in: Preferences.lessonFontRange, step: 1)
                    .accessibilityLabel("Lesson text size")
            }
            Text("Every leg teaches a skill.").font(.system(size: lessonFontSize))
            Button("Back to the Usual Sizes") {
                codeFontSize = Preferences.defaultCodeFontSize
                lessonFontSize = Preferences.defaultLessonFontSize
            }
            Text("⌘+ and ⌘− in the View menu change both; ⌘0 puts them back.").font(.caption).foregroundStyle(.secondary)
        }
    }
}

private struct ShellSettings: View {
    @AppStorage(Preferences.bashPath) private var bashPath = ""
    @AppStorage(Preferences.bash3Path) private var bash3Path = ""
    @AppStorage(Preferences.zshPath) private var zshPath = ""

    var body: some View {
        Form {
            Text("Leave a field empty to use the usual shell. A shell set here is used for every run, and still runs inside the sandbox.")
                .font(.caption).foregroundStyle(.secondary)
            row("Bash 5", .bash, $bashPath)
            row("Bash 3.2", .bash3, $bash3Path)
            row("zsh", .zsh, $zshPath)
        }
    }

    private func row(_ title: String, _ shell: ShellKind, _ path: Binding<String>) -> some View {
        let trimmed = path.wrappedValue.trimmingCharacters(in: .whitespaces)
        let ok = trimmed.isEmpty || FileManager.default.isExecutableFile(atPath: trimmed)
        return VStack(alignment: .leading, spacing: 2) {
            TextField(title, text: path, prompt: Text(shell.defaultPath))
                .font(Theme.code(12))
                .autocorrectionDisabled()
            if !ok {
                Text("No program at \(trimmed); runs would fail. Clear the field to use \(shell.defaultPath).")
                    .font(.caption).foregroundStyle(Theme.warn)
            }
        }
    }
}

private struct SystemsSettings: View {
    @State private var check: SystemsCheck

    init(engine: ShellEngine?, engineError: String?) {
        _check = State(initialValue: SystemsCheck(engine: engine, engineError: engineError))
    }

    var body: some View {
        SystemsCheckView(check: check)
            .frame(maxWidth: .infinity, alignment: .leading)
            .task { await check.run() }
    }
}

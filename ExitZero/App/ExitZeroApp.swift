import SwiftUI

@main
struct ExitZeroApp: App {
    @State private var model: GameModel

    init() {
        Preferences.register()
        _model = State(initialValue: GameModel())
    }

    var body: some Scene {
        WindowGroup("Exit Zero") {
            RootView()
                .environment(model)
                .frame(minWidth: 1000, minHeight: 680)
                .preferredColorScheme(.dark)
        }
        .defaultSize(width: 1320, height: 840)
        .windowToolbarStyle(.unified)
        .commands {
            TextSizeCommands()
            CommandGroup(replacing: .help) {
                Button("Welcome Tour") { model.showWelcome = true }
            }
        }

        Settings {
            SettingsView()
                .environment(model)
                .preferredColorScheme(.dark)
        }
    }
}

/// View ▸ Bigger / Smaller / Actual Size, for code and lesson text together.
private struct TextSizeCommands: Commands {
    @AppStorage(Preferences.codeFontSize) private var codeFontSize = Preferences.defaultCodeFontSize
    @AppStorage(Preferences.lessonFontSize) private var lessonFontSize = Preferences.defaultLessonFontSize

    var body: some Commands {
        CommandGroup(after: .toolbar) {
            Button("Bigger Text") { step(1) }
                .keyboardShortcut("+", modifiers: .command)
                .disabled(codeFontSize >= Preferences.codeFontRange.upperBound && lessonFontSize >= Preferences.lessonFontRange.upperBound)
            Button("Smaller Text") { step(-1) }
                .keyboardShortcut("-", modifiers: .command)
                .disabled(codeFontSize <= Preferences.codeFontRange.lowerBound && lessonFontSize <= Preferences.lessonFontRange.lowerBound)
            Button("Actual Size") {
                codeFontSize = Preferences.defaultCodeFontSize
                lessonFontSize = Preferences.defaultLessonFontSize
            }
            .keyboardShortcut("0", modifiers: .command)
            Divider()
        }
    }

    private func step(_ delta: Double) {
        codeFontSize = min(max(codeFontSize + delta, Preferences.codeFontRange.lowerBound), Preferences.codeFontRange.upperBound)
        lessonFontSize = min(max(lessonFontSize + delta, Preferences.lessonFontRange.lowerBound), Preferences.lessonFontRange.upperBound)
    }
}

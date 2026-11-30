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
    }
}

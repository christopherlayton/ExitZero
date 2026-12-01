import SwiftUI

/// The sidebar's sections.
enum Destination: String, CaseIterable, Identifiable {
    case atlas, campfire, garage, scratchCamp, logbook

    var id: Self { self }

    var title: String {
        switch self {
        case .atlas: "Road Atlas"
        case .campfire: "Campfire"
        case .garage: "Garage"
        case .scratchCamp: "Scratch Camp"
        case .logbook: "Logbook"
        }
    }

    var symbol: String {
        switch self {
        case .atlas: "map"
        case .campfire: "flame"
        case .garage: "wrench.and.screwdriver"
        case .scratchCamp: "tent"
        case .logbook: "book.closed"
        }
    }

    /// What the section is for, under its title in the sidebar's help tag.
    var help: String {
        switch self {
        case .atlas: "The route: every stop is a shell skill."
        case .campfire: "Quick review cards for skills you've cleared."
        case .garage: "Interactive tools that make the shell's invisible steps visible."
        case .scratchCamp: "A free shell and editor, in the sandbox, on a copy of a folder of your own. Unscored."
        case .logbook: "Your rank, miles, badges and Postcards."
        }
    }
}

struct RootView: View {
    @State private var destination: Destination? = .atlas
    @Environment(GameModel.self) private var model
    /// Unit tests host the app; the tour shouldn't open over them.
    private static let isTesting = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    @AppStorage(Preferences.codeFontSize) private var codeFontSize = Preferences.defaultCodeFontSize
    @AppStorage(Preferences.lessonFontSize) private var lessonFontSize = Preferences.defaultLessonFontSize

    var body: some View {
        @Bindable var model = model
        NavigationSplitView {
            List(Destination.allCases, selection: $destination) { item in
                Label(item.title, systemImage: item.symbol)
                    .badge(item == .campfire ? model.reviewQueue().count : 0)
                    .help(item.help)
                    .tag(item)
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 200)
        } detail: {
            switch destination ?? .atlas {
            case .atlas:
                NavigationStack(path: $model.path) {
                    RoadAtlasView()
                        .navigationDestination(for: String.self) { id in
                            if let level = model.level(id: id) {
                                LevelView(level: level)
                            } else {
                                ContentUnavailableView("Level not found", systemImage: "questionmark.circle",
                                                       description: Text(id))
                            }
                        }
                }
            case .campfire:
                CampfireView()
            case .garage:
                GarageView()
            case .scratchCamp:
                ScratchCampView()
            case .logbook:
                LogbookView()
            }
        }
        .overlay(alignment: .bottom) { BadgeToast() }
        .sheet(isPresented: $model.showWelcome) { WelcomeTourView().environment(model) }
        .onAppear {
            if !UserDefaults.standard.bool(forKey: Preferences.hasSeenOnboarding), !Self.isTesting { model.showWelcome = true }
        }
        .environment(\.codeFontSize, CGFloat(codeFontSize))
        .environment(\.lessonFontSize, CGFloat(lessonFontSize))
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
            model.save()
        }
    }
}

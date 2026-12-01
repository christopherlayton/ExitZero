import SwiftUI

/// The Garage: the interactive tools, free to play with. Garage *levels* (with goals) are stops
/// on the Road Atlas.
struct GarageView: View {
    @Environment(GameModel.self) private var model
    @State private var open: GarageTool?

    var body: some View {
        ZStack {
            SkyView(animated: false)
            if let tool = open {
                VStack(spacing: 0) {
                    HStack {
                        Button { open = nil } label: { Label("Garage", systemImage: "chevron.left") }
                        Spacer()
                        Label(tool.title, systemImage: tool.symbol).font(.headline)
                        Spacer()
                    }
                    .padding(10)
                    .background(.black.opacity(0.3))
                    ScrollView {
                        FreePlayTool(tool: tool, engine: model.engine, glovebox: Bundle.main.url(forResource: "glovebox", withExtension: nil, subdirectory: "Content"))
                            .padding(20)
                            .frame(maxWidth: 900)
                            .frame(maxWidth: .infinity)
                    }
                    .background(.ultraThinMaterial)
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("The Garage").font(Theme.titleFont)
                        Text("Tools that make the shell's invisible steps visible. Play freely here; Garage stops on the "
                             + "Road Atlas set goals and then ask you to do the same thing in the shell.")
                            .foregroundStyle(.secondary)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 12)], spacing: 12) {
                            ForEach(GarageTool.allCases) { tool in
                                Button { open = tool } label: {
                                    card(tool.title, tool.symbol, tool.blurb, ready: true)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(28)
                    .frame(maxWidth: 900)
                }
            }
        }
        .navigationTitle("Garage")
    }

    private func card(_ name: String, _ symbol: String, _ detail: String, ready: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(name, systemImage: symbol).font(.headline)
                Spacer()
                if !ready { Text("Coming").font(.caption2.weight(.semibold)).foregroundStyle(.secondary) }
            }
            Text(detail).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(ready ? Theme.accent.opacity(0.5) : .clear))
        .opacity(ready ? 1 : 0.6)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint(ready ? "Opens the tool" : "Not built yet")
    }
}

/// A tool with no goals, for playing with in the Garage.
private struct FreePlayTool: View {
    let tool: GarageTool
    @State private var expansion: ExpansionEngineModel
    @State private var pipeline: PipelineGarageModel
    @State private var glob: GlobGardenModel
    @State private var permissions = PermissionsPanelModel(settings: GarageSettings())
    @State private var plumbing = RedirectionPlumbingModel(settings: GarageSettings())
    @State private var junction = ExitCodeJunctionModel(settings: GarageSettings())
    @State private var regex: RegexRoadSignsModel
    @State private var processTree: ProcessTreeModel
    @State private var pathFinder: PathFinderModel
    @State private var cron = CronClockModel(settings: GarageSettings())

    init(tool: GarageTool, engine: ShellEngine?, glovebox: URL?) {
        self.tool = tool
        _expansion = State(initialValue: ExpansionEngineModel(settings: GarageSettings(), engine: engine))
        _pipeline = State(initialValue: PipelineGarageModel(settings: GarageSettings(), engine: engine, files: glovebox))
        _glob = State(initialValue: GlobGardenModel(settings: GarageSettings(), engine: engine))
        _regex = State(initialValue: RegexRoadSignsModel(settings: GarageSettings(), engine: engine))
        _processTree = State(initialValue: ProcessTreeModel(settings: GarageSettings(), engine: engine))
        _pathFinder = State(initialValue: PathFinderModel(settings: GarageSettings(), engine: engine))
    }

    var body: some View {
        switch tool {
        case .expansionEngine: ExpansionEngineView(model: expansion)
        case .pipelineGarage: PipelineGarageView(model: pipeline)
        case .globGarden: GlobGardenView(model: glob)
        case .permissionsPanel: PermissionsPanelView(model: permissions)
        case .redirectionPlumbing: RedirectionPlumbingView(model: plumbing)
        case .exitCodeJunction: ExitCodeJunctionView(model: junction)
        case .regexRoadSigns: RegexRoadSignsView(model: regex)
        case .processTree: ProcessTreeView(model: processTree)
        case .pathFinder: PathFinderView(model: pathFinder)
        case .cronClock: CronClockView(model: cron)
        }
    }
}

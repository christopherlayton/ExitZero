import Foundation

/// The welcome tour's systems check (also in Settings): is everything Exit Zero needs on this Mac?
/// Every probe that runs a shell goes through the engine, so it runs in the sandbox like
/// everything else, and a working sandbox is itself the first thing checked.
@MainActor @Observable
final class SystemsCheck {
    struct Item: Identifiable, Equatable {
        enum State: Equatable { case checking, ok(String), problem(String) }
        let id: String
        let title: String
        /// What to do if it's missing.
        let fix: String
        var state: State = .checking
    }

    private(set) var items: [Item] = []
    private(set) var running = false
    private let engine: ShellEngine?
    private let engineError: String?

    init(engine: ShellEngine?, engineError: String? = nil) {
        self.engine = engine
        self.engineError = engineError
        items = Self.blank
    }

    static let blank: [Item] = [
        Item(id: "sandbox", title: "The sandbox (sandbox-exec)",
             fix: "Exit Zero won't run any code without it. It comes with macOS; if it's missing, this Mac can't run Exit Zero's levels."),
        Item(id: "bash", title: "Bash 5 (Homebrew)", fix: "Install it with Homebrew: brew install bash"),
        Item(id: "bash3", title: "Bash 3.2 (/bin/bash)", fix: "It comes with macOS. A few levels use it to show what older scripts meet."),
        Item(id: "zsh", title: "zsh", fix: "It comes with macOS (/bin/zsh)."),
        Item(id: "shellcheck", title: "ShellCheck", fix: "Install it with Homebrew: brew install shellcheck. Without it the Inspection tab and a few checks can't work."),
        Item(id: "jq", title: "jq", fix: "macOS 15 and later include /usr/bin/jq; the runner needs it."),
    ]

    var allOK: Bool { items.allSatisfy { if case .ok = $0.state { true } else { false } } }

    func run() async {
        guard !running else { return }
        running = true
        defer { running = false }
        items = Self.blank
        guard let engine else {
            for i in items.indices { items[i].state = .problem(engineError ?? "Exit Zero's shell runner is missing.") }
            return
        }
        // jq is needed by the runner itself, so look for it directly first.
        set("jq", FileManager.default.isExecutableFile(atPath: "/usr/bin/jq") ? .ok("/usr/bin/jq") : .problem("Not found at /usr/bin/jq."))

        let probe = try? await engine.run(ShellJob(shell: .zsh, code: "print -r -- $ZSH_VERSION", timeLimit: 10))
        switch probe?.status {
        case .ok?:
            set("sandbox", .ok("Working: a test write outside the run folder was blocked."))
            set("zsh", .ok("zsh \(probe!.stdout.trimmingCharacters(in: .whitespacesAndNewlines))"))
        case .sandboxUnavailable?:
            set("sandbox", .problem(probe?.message ?? "The sandbox isn't working."))
            for id in ["zsh", "bash", "bash3", "shellcheck"] { set(id, .problem("Not checked: nothing runs without the sandbox.")) }
            return
        default:
            set("sandbox", .problem(probe?.message ?? "The runner couldn't start."))
            set("zsh", .problem(probe?.message ?? "Couldn't run zsh."))
        }

        for (id, shell, minimum) in [("bash", ShellKind.bash, 5), ("bash3", ShellKind.bash3, 3)] {
            let r = try? await engine.run(ShellJob(shell: shell, code: "echo \"$BASH_VERSION\"", timeLimit: 10))
            let version = r?.stdout.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if r?.status == .ok, let major = Int(version.prefix { $0.isNumber }), major >= minimum {
                set(id, .ok("Bash \(version)"))
            } else {
                set(id, .problem(r?.message ?? (version.isEmpty ? "Not found." : "Found Bash \(version), which is too old.")))
            }
        }

        let sc = try? await engine.run(ShellJob(code: "\(Inspection.shellcheck) --version | sed -n 's/^version: //p'", timeLimit: 10))
        let scVersion = sc?.stdout.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        set("shellcheck", sc?.exitCode == 0 && !scVersion.isEmpty ? .ok("ShellCheck \(scVersion)") : .problem("Not found at \(Inspection.shellcheck)."))
    }

    private func set(_ id: String, _ state: Item.State) {
        if let i = items.firstIndex(where: { $0.id == id }) { items[i].state = state }
    }
}

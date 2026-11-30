# Exit Zero — notes for Claude

A personal macOS SwiftUI game for learning the command line and shell scripting (Bash and zsh), with a
vanlife / road-trip theme. Sister app to Sample Space (`~/Developer/SampleSpace`, the R game), whose
code and decisions log are the starting point. The full design and the step checklist are in `PLAN.md`;
the story is in `STORY.md`.

## How to work in this repo
- When asked to "do the next step", read `PLAN.md`, do the first unchecked step only, then tick its box and add a dated line to the Decisions log.
- Finish each session with the app building. If a step can't be finished, write what's left under that step in `PLAN.md`.
- Commit at the end of each step, then push `main` to origin (github.com/christopherlayton/ExitZero, private for now; don't change its visibility unless asked).
- When porting a piece from Sample Space, read its entry in Sample Space's `PLAN.md` decisions log first, and keep what was learned there (e.g. TextKit 1 editor, missing keys in saves decode as defaults).

## Build
Xcode-beta is the only Xcode and is not the selected toolchain, so scripts set
`DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer`. Use the same prefix for any direct `xcodebuild` call.
`ExitZero.xcodeproj` is generated and git-ignored: edit `project.yml`, never the `.pbxproj`.
- `scripts/build.sh`: regenerate the project and build Debug into `build/DerivedData`.
- `scripts/run.sh [app args]`: build and launch, e.g. `scripts/run.sh -ProgressFile /tmp/try.json -UnlockAll YES`.
- `scripts/test.sh [xcodebuild args]`: unit tests (Swift Testing). Tests use temporary progress files, never the real save.
- `scripts/package.sh`: Release build wrapped in `build/ExitZero-<version>.pkg`.
- `swift scripts/make_app_icon.swift`: redraw the app icon into `ExitZero/Assets.xcassets`.
- `scripts/validate_content.sh [filter]`: check Content/ (see its header). Needs the sandbox; stops if it's unavailable.
- `swift scripts/make_glovebox.swift`: regenerate `Content/glovebox` (deterministic, seed 1990); levels with `"glovebox": true` copy parts of it into `files/`.
- `zsh Shell/runner.zsh job.json [result.json]`: run one job through the sandbox from the command line (job fields in the runner's header). This is the only way level code may run.

## Safety rules (always)
- Learner code, solutions, starters and Predict snippets only ever run through `Shell/runner.zsh`, under `sandbox-exec`, in a throwaway folder with a fake `HOME`. Never run level code directly in your own shell, not even to test it.
- If `sandbox-exec` is missing or fails, the app and the validator refuse to run code; they never fall back to running unsandboxed.
- Commands with effects outside the sandbox (`sudo`, `open`, `osascript`, `launchctl`, `defaults write`, `curl`, …) are mocked in `Shell/mocks/`.

## Conventions
- App Sandbox is off for the app itself (it runs shells and `sandbox-exec`).
- Levels are folders under `Content/leg-NN-slug/` (level.json, lesson.md, starter/solution `.sh` or `.zsh`, check.zsh, optional setup.sh and a `files/` fixture tree); each leg has a leg.json with `briefing` and `postcard`. Run `scripts/validate_content.sh` after adding or changing levels: solutions must pass, starters must not, Predict answers must match the real shell, Bash solutions must be ShellCheck-clean.
- `"shell"` in level.json is `bash` (Homebrew Bash 5), `bash3` (`/bin/bash` 3.2) or `zsh`. Teach macOS's BSD tools by default; note GNU differences.
- Story numbers come from the generated glovebox drive (`scripts/make_glovebox.swift`) or `Content/data-bank/`, with the command that reproduces each in `STORY.md`.
- Explanations must be correct for the shell named; when Bash and zsh differ, say so.

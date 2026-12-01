# Exit Zero — build plan

*A gamified macOS app for learning the command line and shell scripting in Bash and zsh.*
Working title: **Exit Zero** (a highway exit, and the exit status every good script ends with). You
bought an old camper van called the *Shebang*, and the road atlas is the curriculum: every stop on
the route is a shell skill, and every challenge runs **real Bash or zsh** on your Mac, inside a
sandbox, and checks the result.

A sister app to **Sample Space** (`~/Developer/SampleSpace`, the R and statistics game). Same
engine ideas, same content-as-folders format, same step-by-step build; new theme, new language and
new safety requirements, because shell code can touch the real filesystem.

---

## 1. The game in one page

**Core loop:** open the Road Atlas → pick an unlocked stop → read a short briefing → do the
challenge (real shell code, run in a sandbox) → earn miles and 1–3 stars → unlock the next stop.
Skills you've cleared come back later at the *Campfire* (spaced-repetition review) so they stick.

**Why it's visual:** the shell's hardest ideas are invisible: how a line is split into words, what
a glob matches, where stdout and stderr go, which process holds which variable. The *Garage* holds
native interactive tools that make them visible (an expansion engine that shows each step of how a
command line becomes arguments, a plumbing diagram of file descriptors, a glob garden of files that
light up). After every script runs, the **Files** tab shows the sandbox's folder tree before and
after, with new, changed and deleted files coloured, so you *see* what `mv *.JPG photos/` did.

### Level types
| Type | What you do | Example |
|---|---|---|
| **Briefing** | Read a short lesson, answer 1–2 check questions | "What is a shell? Bash vs zsh on a Mac" |
| **Script** | Write a script in the editor; the shell runs it in the sandbox; automatic checks pass/fail with friendly feedback | "Count the fuel receipts from 2019" |
| **Terminal** | Type commands one at a time at a real prompt in a sandboxed session until the goal state is reached | "Tidy the glovebox: one folder per year" |
| **Predict** | Guess what a command prints *before* running it | "What does `echo "$x"` print vs `echo $x` when `x='a   b'`?" |
| **Breakdown** (Debug) | Fix a broken script | A rename loop that breaks on `my photo.jpg` |
| **Finder Translate** | See a Finder / macOS GUI action (screens drawn as cards), write the command that does the same | Select all `.HEIC` in Downloads → Move to "Photos 2024" → `mv ~/Downloads/*.HEIC ~/Pictures/Photos\ 2024/` |
| **Garage** (Lab) | Use an interactive tool with a goal to hit, then "now do it in the shell" | Make the glob match exactly the five 2019 JPEGs |
| **Long Haul** (Boss) | A multi-step realistic script: arguments, safety checks, the work, a report, tests | "Rename 400 trip photos by date, safely, with a dry-run mode" |

### Game systems
- **Miles (XP) and ranks:** Passenger → Navigator → Driver → Mechanic → Road Captain → Shell Nomad (thresholds tuned once content exists, as in Sample Space).
- **Stars per stop:** ★ pass, ★★ no hints, ★★★ within par Checks (Run is free).
- **Solar charge (streak):** a day of practice charges the house battery; each day away drains 25%; four days away empties it and the streak restarts. Miles, stars and badges are never lost.
- **Badges:** First Pipe, Quote Whisperer, Exit Zero (first script that exits 0 on every hidden test), Spaces in Filenames Survivor, Clean Inspection (ShellCheck-clean Long Haul), Dotfile Decorator, Bash 3.2 Archaeologist, Safe Hands (used a dry-run before a destructive step), Night Driver, Campfire Regular, Leg Complete, Full Tank.
- **Campfire (review):** quick-fire cards (fill-in-the-command, concept MCQs, "which tool?": grep / sed / awk / cut / sort / find / xargs / tr) on a Leitner schedule; every quiz question you've answered joins the deck.
- **Postcards (story):** each leg you finish recovers one Postcard from the previous owner's archive (see `STORY.md`).

### Curriculum (legs of the road trip)
Bash is the default scripting language (portable, what most scripts online are written in); zsh is
the Mac's interactive shell, so every leg has "zsh note" call-outs where the two differ, and Leg 10
is all zsh. Tools are the ones macOS ships (BSD `sed`, `awk`, `find`), with GNU differences pointed
out where they bite.

| # | Leg | Shell skills | Concepts |
|---|---|---|---|
| 0 | The Driveway | prompt, commands, arguments, options, `echo`, `pwd`, `ls`, `cd`, `man`, `--help`, history, tab completion | what a shell and a terminal are; Bash vs zsh on macOS |
| 1 | Cubby Hollow | absolute/relative paths, `~ . ..`, `ls -la`, `mkdir -p`, `touch`, `cp`, `mv`, `rm` (safely), hidden files, `find` basics, `du`, `file` | the filesystem as a tree; nothing goes to the Trash |
| 2 | Pipeline Pass | stdin/stdout/stderr, `\|`, `>`, `>>`, `<`, `2>`, `2>&1`, `tee`, `/dev/null`, `cat head tail wc sort uniq cut tr` | small tools joined by pipes; file descriptors |
| 3 | Quote Canyon | variables, single/double/no quotes, `$(...)`, `$((...))`, brace expansion, globbing, `printf` vs `echo` | the order of expansions; word splitting; why to quote |
| 4 | Shebang Springs | shebang, `chmod +x`, `./script`, `$PATH`, `$1 $# "$@"`, `shift`, `exit`, `$?`, `read -r`, comments, `set -euo pipefail` (and its traps) | exit status as the language of success |
| 5 | Fork Junction | `if`, `test` / `[ ]` / `[[ ]]`, string, number and file tests, `&&` / `\|\|`, `case`, `(( ))` | conditions are commands |
| 6 | Switchback Ridge | `for`, `while IFS= read -r`, `until`, `break` / `continue`, looping over files safely, `find -print0 \| xargs -0`, `{1..10}` vs `seq` | spaces and newlines in filenames |
| 7 | Function Falls | functions, `local`, return vs output, arguments, `source`, small libraries, `mktemp`, `trap ... EXIT` | scope; cleaning up after yourself |
| 8 | Sed & Awk Badlands | `grep -E`, regular expressions (BRE vs ERE), `sed` (BSD `-i ''`), `awk` fields, sums and groups, `sort -k -t`, `join`, `paste`, `column` | text as data; CSV pitfalls |
| 9 | Parameter Plains | indexed arrays, associative arrays (Bash 4+ / zsh), `${var:-default}`, `${var#}` `${var%}`, `${var//a/b}`, `${#var}`, substrings, case changes | Bash vs zsh arrays (zsh counts from 1); Bash 3.2 limits |
| 10 | Dotfile Harbor | `.zshrc` / `.zprofile` / `.zshenv`, `PROMPT`, aliases, `setopt`, `autoload`, `fpath`, glob qualifiers `*(.om[1,5])`, `zmv`, completion basics, `.bashrc` vs `.bash_profile` | login vs interactive shells; making your own shell yours |
| 11 | Process Pines | processes, `ps`, `&`, `jobs`, `wait`, `kill`, signals, subshells vs the current shell, `export` and the environment, pipeline exit status, `xargs -P` | why `cd` in a subshell or `\| while read` loses changes |
| 12 | Mac Mesa | `open`, `pbcopy`/`pbpaste`, `mdfind`, `plutil`, `defaults read`, `sips`, `osascript`, `say`, `caffeinate`, launchd agents vs `cron` | macOS-only tools; scheduling (mocked, see §2) |
| 13 | The Coast | `getopts`, usage messages, logging, dry-run flags, error handling, ShellCheck, a tiny test harness, Long Hauls and the finale *The Whole Shebang* | robust, readable, tested scripts |
| 14 | *(optional)* Research Rig | `Rscript` in scripts, `quarto render`, batch-processing data files, `make` basics | a reproducible analysis pipeline: the bridge back to Sample Space |

### Garage tools (native interactive instruments)
**Expansion Engine** (type a command line; watch brace, tilde, parameter, command and arithmetic
expansion, word splitting, globbing and quote removal happen one stage at a time, ending in the
argument list the command actually receives) · **Pipeline Garage** (build a pipeline from blocks;
see the text flowing between every stage) · **Glob Garden** (a folder of files; type a glob and
matches light up; Bash vs zsh `nomatch`, dotfiles, `**`) · **Permissions Panel** (toggle rwx bits for
user/group/other; octal, symbolic and the `ls -l` string update together) · **Redirection
Plumbing** (file descriptors 0/1/2 as pipes; apply `>`, `2>&1`, `|` one at a time and see why
`2>&1 >file` and `>file 2>&1` differ) · **Exit Code Junction** (commands as road junctions:
`&&`, `||`, `;`, `!`, `set -e`; drive a status through and see which commands run) · **Regex Road
Signs** (pattern tester with highlighted matches and capture groups, BRE vs ERE vs zsh patterns) ·
**Process Tree** (spawn subshells, pipes and `&` jobs; see which process holds which variable and
what `export` passes down) · **PATH Finder** (how a command name is resolved: alias → function →
builtin → `$PATH` directories in order; `type -a`) · **Cron Clock** (a cron expression and a
launchd `StartCalendarInterval` side by side, with the next ten run times).

---

## 2. Architecture

- **App:** SwiftUI, Swift 6, macOS 15+ target, `@Observable` state. A road-trip look: a hand-drawn
  road atlas with stops along a winding route, the van icon parked at your current stop, a slow
  day/night sky (paused with Reduce Motion). Swift Charts and `Canvas` for the Garage tools.
- **Start from Sample Space's code.** Step 1 copies the parts that carry over unchanged in spirit
  from `~/Developer/SampleSpace/SampleSpace/` and renames them: `Editor/CodeEditor.swift`,
  `Models/MarkdownBlocks.swift`, `Models/PilotProgress.swift` (→ `DriverProgress`), `Fuel.swift`
  (→ `SolarCharge`), `Rank.swift`, `Badges.swift`, `Unlocks.swift`, `StarScore.swift`,
  `Review.swift`, `Quiz.swift`, `LevelSession.swift`, the celebration views, `Preferences.swift`,
  `scripts/build.sh` / `run.sh` / `test.sh` / `package.sh`, and `make_app_icon.swift`. R-specific
  pieces (REngine, RSyntax, QuartoRenderer, SPSS, the stats labs) are *not* copied. Read Sample
  Space's `PLAN.md` decisions log for why each piece works the way it does.
- **Project file:** generated by **XcodeGen** from `project.yml`; `ExitZero.xcodeproj` is
  git-ignored.
- **Build:** Xcode-beta is the only Xcode on this Mac and isn't the selected toolchain, so every
  build uses `DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer`.
- **App Sandbox: off** (the app runs shells and `sandbox-exec`). Personal app, not for the App
  Store. The *learner's* code is sandboxed instead; see Safety.
- **Shell engine:** a Swift `actor ShellEngine` runs `zsh Shell/runner.zsh job.json`.
  `runner.zsh` (zsh, because macOS always has zsh 5.9; JSON via the system `/usr/bin/jq`) builds a
  fresh run folder, copies the level's fixture files into it, runs `setup.sh`, runs the learner's
  code in the chosen shell under the sandbox, captures stdout, stderr (separately and interleaved),
  the exit status, an optional `xtrace` trace, the shell's final state, and a snapshot of the
  folder tree before and after; then runs the level's checks and writes `result.json`. Same
  job/result idea as Sample Space's `runner.R`, so the content validator can call it from the
  command line.
  - **Shells:** a level says `"shell": "bash"` (Homebrew Bash 5, `/opt/homebrew/bin/bash`),
    `"bash3"` (macOS's `/bin/bash` 3.2.57, for portability lessons) or `"zsh"` (`/bin/zsh` 5.9).
  - **Final state:** an `EXIT` trap installed before the learner's code dumps variables
    (`declare -p` / `typeset -p`), functions, aliases, options and `pwd` to a file. If the learner
    replaces the EXIT trap, the dump is skipped and checks that need it say why.
  - **Script levels** run the code as a file (`bash script.sh args < stdin`). Checks can run it
    again with other arguments and input (hidden test cases, e.g. a filename with spaces), each in
    its own fresh copy of the fixture folder.
  - **Terminal levels** keep one sandboxed shell process alive with pipes; each command is sent
    followed by a sentinel `printf` that reports its exit status and marks the end of its output.
    History, state and the folder persist across commands until Reset. Checks run on the final
    state plus the command history. (A real PTY, for programs that need a terminal, is a later
    option; levels avoid them.)
- **Safety (non-negotiable; tested in Step 2):**
  - Every run happens in a fresh folder under the app's temp directory, with a fake `HOME`
    (`run/home`), `TMPDIR` inside it, `cwd` inside it, and a clean environment (`env -i` plus a
    fixed `PATH`, `LANG`, `TERM=dumb`).
  - The shell runs under **`sandbox-exec`** with a generated profile: file writes denied
    everywhere except the run folder and `/dev/null` / `/dev/tty`; network denied; reads of the
    real home folder denied (privacy) except the run folder; process exec allowed. Checked on this
    Mac on 2026-11-30: a write to `$HOME` fails with "operation not permitted" and `curl` cannot
    resolve hosts. `sandbox-exec` is deprecated by Apple but present; if it ever disappears, the
    app refuses to run code and says why (never runs unsandboxed).
  - Limits: wall-clock time limit with the whole process group killed; `ulimit` on processes
    (fork bombs), file size and CPU; output capped.
  - **Mocks:** a `mocks/` folder first on `PATH` holds stand-ins for commands with side effects
    outside the sandbox (`sudo`, `open`, `osascript`, `say`, `launchctl`, `defaults write`,
    `pbcopy`, `curl`/`wget` for download levels). Each mock records its arguments to a log that
    checks can read (`expect_mock_called open "report.pdf"`) and prints a believable reply.
- **Checks** are zsh files using helpers from `Shell/checks.zsh` (documented at the top of the
  file), each with optional `--label` and `--message`: `expect_exit`, `expect_stdout` (exact /
  line / regex), `expect_stderr`, `expect_stderr_empty`, `expect_file` (exists / content /
  regex), `expect_no_file`, `expect_dir`, `expect_mode`, `expect_tree` (the whole folder matches a
  listing), `expect_unchanged` (a file the script must not touch), `expect_var`, `expect_function`,
  `call_function` (source the script in a fresh sandbox, call a function, compare output and
  status), `run_script` (run again with args/stdin in a fresh fixture copy), `expect_used` /
  `expect_not_used` (tokens in the learner's code, parsed with zsh's `${(z)}`, so comments and
  strings don't count), `expect_history` (terminal levels), `expect_mock_called`,
  `expect_shellcheck_clean`, `step n` (Long Haul grouping). A check that errors is flagged
  `internal` (a broken level, not a learner mistake).
- **Content is data, not Swift code.** Each level is a folder:
  ```
  Content/leg-02-pipeline-pass/03-fuel-receipts/
    level.json     # id, title, type, shell, miles, par, hints, unlocks, …
    lesson.md      # briefing (Markdown; {{gui}}, {{tree}} placeholders)
    starter.sh     # what the editor starts with (.zsh for zsh levels)
    solution.sh    # reference answer
    check.zsh      # checks
    setup.sh       # optional, runs silently in the sandbox first
    files/         # optional fixture tree copied into the sandbox (the glovebox drive)
  ```
  Each leg folder also has a `leg.json` (name, skills, map position, `briefing`, `postcard`) and
  an optional `review.json` of Campfire cards.
- **Content validator:** `scripts/validate_content.sh` checks JSON and ids, runs every solution
  (must pass, no internal check errors) and starter (must not pass), runs every Predict question in
  its shell and requires the output to match the right choice and no other, parses every Campfire
  fill card with `bash -n` / `zsh -n`, runs ShellCheck on Bash solutions (must be clean unless the
  level lists the codes it allows), and runs `"portable": true` levels under Bash 3.2 too.
- **Shell-aware help:** `ErrorExplainer` gives plain-English tips under the shell's own message:
  command not found (typo, `$PATH`, not executable), No such file or directory, Permission denied
  (`chmod +x`), syntax error near unexpected token, `[: missing ]`, unary operator expected (an
  unquoted empty variable), bad substitution (Bash 3.2 or `sh`), unbound variable (`set -u`),
  integer expression expected, zsh's "no matches found", "parse error near".
- **Inspection tab:** ShellCheck findings for Bash code, each with its SC code and a one-line
  plain-English reason. ShellCheck doesn't understand zsh, so zsh levels get `zsh -n` only.
- **Progress:** one JSON file in `~/Library/Application Support/ExitZero/`; launch flags
  `-ProgressFile /path.json` and `-UnlockAll YES` as in Sample Space.
- **Data:** the **glovebox drive** (the previous owner's archive: trip folders, photo files named
  every which way, fuel receipts CSVs in three date formats, campsite notes, a crate of
  half-working scripts) is fictional and generated reproducibly by `swift
  scripts/make_glovebox.swift` (fixed-seed PRNG, no extra dependencies). Each level folder that
  uses part of it keeps its own copy under `files/`; a test fails if a copy drifts from the
  generator's output. A **data bank** (`Content/data-bank/`) holds real public datasets for the
  text-processing legs, each with source, licence and the levels that use it in its README.
  Candidates to confirm in Step 6: US National Park Service annual visitation by park (US
  government work, public domain), EIA weekly retail gasoline prices (public domain), US scenic
  byways list.

---

## 3. Build steps (one Claude session each)

Each step is sized to fit one session and ends with something that builds and runs. **Start each
session in this folder and say: "Do the next step in PLAN.md."** Tick the box and add a line to the
Decisions log when a step is finished.

Size: **S** small · **M** medium · **L** large (may need a second session).

- [x] **Step 0 — Setup (you, ~10 min, no Claude needed).** Install Bash 5, ShellCheck and shfmt (§4). XcodeGen is already installed.
- [x] **Step 1 — App skeleton (M).** `git init`; `project.yml` (bundle id `app.exitzero.ExitZero`); copy and rename the reusable Sample Space pieces listed in §2 (strip anything R-specific; it should build with placeholder data); app shell with sidebar (Road Atlas / Campfire / Garage / Logbook), placeholder atlas with a winding road and a few stops, sky background; `.gitignore`; builds and launches.
- [x] **Step 2 — Shell engine and sandbox (L).** `Shell/runner.zsh` + `Shell/checks.zsh` (documented at the top of each); sandbox profile generation; mocks folder; limits; the final-state dump; before/after tree snapshots; `xtrace` capture; Swift `ShellEngine` actor with a watchdog. Unit tests that run real shells, including escape attempts that must fail: writing to the real home, reading `~/Documents`, network access, `sudo`, a fork bomb, an infinite loop, `exit` in the middle, a replaced EXIT trap, 10 MB of output, a filename with a newline.
- [x] **Step 3 — Content format (S).** Level/leg models, loader, `validate_content.sh`, `make_glovebox.swift` (first version), three sample levels in Leg 0.
- [x] **Step 4 — Script level screen (L).** Editor with Bash/zsh syntax highlighting, Run / Check / Hint / Reset, output panel with **Terminal** (interleaved stdout/stderr, stderr in red, exit status badge), **Files** (before/after tree with new/changed/deleted colouring and a file viewer), **Trace** (the `xtrace` lines, toggled) and **Checks** tabs; error tips; star scoring. **Milestone: a playable vertical slice; you can start learning here.**
- [x] **Step 5 — Progress and game systems (M).** Miles, ranks, stars, solar charge/streak, badges, atlas unlocking, celebrations, saved progress, the Logbook (profile) with Postcards.
- [x] **Step 6 — Content: Legs 0–2 (M, content only).** ~25 levels: first commands, files and folders, pipes and redirection. Confirm and add the first data-bank dataset (licence in its README). Story `briefing`/`postcard` for each leg.
  - Finished 2026-12-01 (the data bank was added once Christopher approved the download).
- [x] **Step 7 — Terminal levels + Garage framework + first two tools (L).** The persistent sandboxed prompt (history, ↑/↓, Ctrl-C to interrupt, Reset); Garage container (goals on readings, "now do it in the shell" hand-off), as Sample Space's lab framework; **Expansion Engine** and **Pipeline Garage**.
- [x] **Step 8 — More level types (M).** Briefing quizzes, Predict (run in the real shell once answered), Breakdown (debug), Finder Translate (GUI action cards drawn natively), the ShellCheck **Inspection** tab.
- [x] **Step 9 — Content: Legs 3–5 (M, content only).** Quoting and expansion, first scripts, conditionals.
- [x] **Step 10 — Garage, round 2 (L).** Glob Garden, Permissions Panel, Redirection Plumbing, Exit Code Junction, Regex Road Signs; each with a scored Garage level.
- [ ] **Step 11 — Content: Legs 6–8 (M, content only).** Loops, functions, grep/sed/awk.
- [ ] **Step 12 — Campfire review (M).** Spaced-repetition scheduler (port Sample Space's Leitner boxes), card types (fill, concept, which-tool), daily goal, `review.json` per leg.
- [ ] **Step 13 — Content + Garage: Legs 9–11 (L).** Arrays and parameter expansion, zsh and dotfiles (sandboxed fake `HOME`/`ZDOTDIR`; `zsh -i -c` to test prompts and aliases), processes; Process Tree, PATH Finder and Cron Clock.
- [ ] **Step 14 — Long Hauls + Legs 12–13 (L).** Multi-step Boss levels with the step bar; macOS tools with mocks; robust-script craft (getopts, dry-run, logging, tests); the finale **The Whole Shebang**; the **Scratch Camp** (a free sandboxed terminal and editor on copies of your own files, unscored).
- [ ] **Step 15 — Polish (M).** App icon (a van on a road under a `#!` sign, drawn in code), sounds, welcome tour with a systems check (Bash 5, ShellCheck, jq, sandbox-exec), settings (text sizes, shell paths), accessibility, performance pass, `package.sh`.
- [ ] **Step 16 — *(optional)* Research Rig (M).** Scripts that run `Rscript` and `quarto render`, batch-process data files, and a first `Makefile`; R is at `/usr/local/bin/Rscript`. Levels skip themselves with a clear message if R or Quarto is missing.

**Usage tips:** content steps (6, 9, 11) are the cheapest and can be split at leg boundaries. If a
session runs short, stop at a point where the app builds, note where you stopped under the step,
and the next session continues from there.

---

## 4. Setup commands (Step 0)

```bash
brew install bash shellcheck shfmt
```

Check:
```bash
/opt/homebrew/bin/bash --version | head -1
```
```bash
shellcheck --version
```

---

## 5. Environment facts (checked 2026-11-30)
- macOS 27.3 (26C5047e), Apple silicon (arm64).
- `/bin/bash` is GNU Bash 3.2.57 (Apple's last GPLv2 Bash).
- Step 0 (2026-11-30, Homebrew): Bash 5.3.20 at `/opt/homebrew/bin/bash`, ShellCheck 0.11.0, shfmt 3.14.1.
- `/bin/zsh` is zsh 5.9 (the default login shell).
- `/usr/bin/jq` is jq 1.7.1 (Apple build).
- `awk` is BSD awk (one-true-awk 20200816); `sed` is BSD sed (no `--version`; `-i` needs an argument).
- `/usr/bin/sandbox-exec` present and working: a test profile allowed writes only in one folder, blocked a write to `$HOME` and blocked network.
- Not installed (not needed): bats, GNU coreutils/gawk/gsed.
- Xcode 27.0 beta at `/Applications/Xcode-beta.app` (only Xcode; not the selected toolchain). XcodeGen at `/opt/homebrew/bin/xcodegen`.
- R 4.5.3 at `/usr/local/bin/Rscript` and Quarto installed (for the optional Research Rig).

## 6. Decisions log
- 2026-11-30 — Planned as a sister app to Sample Space: native SwiftUI app driving the real system shells (not an emulated shell or a web terminal), so what you learn is exactly what your Mac does.
- 2026-11-30 — Learner code always runs under `sandbox-exec` in a throwaway folder with a fake `HOME`, no network and resource limits; the app never runs learner code unsandboxed.
- 2026-11-30 — Bash 5 (Homebrew) is the default scripting shell, zsh for interactive and dotfile lessons, Bash 3.2 only for portability lessons. macOS's BSD tools are taught as the default, with GNU differences noted.
- 2026-11-30 — Harness written in zsh with the system `jq`, so it needs nothing beyond macOS and the content validator can run it directly.
- 2026-11-30 — Levels stored as folders of plain files (same format as Sample Space) so content grows without touching Swift.
- 2026-11-30 — Step 0: Bash 5.3.20, ShellCheck 0.11.0 and shfmt 3.14.1 installed with Homebrew and checked.
- 2026-11-30 — Step 1: app skeleton. `git init` (branch `main`); `project.yml` (bundle id `app.exitzero.ExitZero`, macOS 15, Swift 6, App Sandbox off, ExitZero + ExitZeroTests targets); `ExitZero.xcodeproj` generated and git-ignored. Scripts ported from Sample Space: `scripts/build.sh`, `run.sh` (passes extra args to the app, e.g. `-ProgressFile`), `test.sh`, `package.sh`, `make_app_icon.swift` (a placeholder dusk-road icon; Step 15 draws the planned van under a `#!` sign). **Ported and renamed:** `PilotProgress` → `DriverProgress` (missing keys still decode as defaults), XP → `Miles`, `FuelState` → `SolarCharge` (same rules: 25% drain per missed day, streak resets when flat), `Rank` (Passenger → Navigator → Driver → Mechanic → Road Captain → Shell Nomad; **thresholds are placeholders** until content exists), `Badges` (the 12 from §1; Leg Complete, Full Tank, Quote Whisperer, Dotfile Decorator, Bash 3.2 Archaeologist, Night Driver (22:00–05:00) and Campfire Regular are worked out from progress; First Pipe, Exit Zero, Spaces Survivor, Clean Inspection and Safe Hands are marked `fromRuns` and need the engine; the one-line definitions are my reading of the badge names, so adjust freely), `UnlockState` (sectors → legs; optional legs don't block), `StarScore` (unchanged: Run free), `Quiz`, `MarkdownBlocks`, `Review` (Campfire: `which_test`/`StatTest` → `which_tool`/`ShellTool` with grep sed awk cut sort find xargs tr; **fill answers no longer ignore all spaces or treat ' and " alike**, since `a=1` ≠ `a = 1` and `'$x'` ≠ `"$x"` in the shell: only curly quotes, the ends, and runs of spacing outside quotes are forgiven), `LevelSession` (R engine removed; Step 4 calls `recordRun`/`recordCheck(_:)` with `CheckResult`s), `CodeEditor` (TextKit 1 kept; `ShellTextView` indents after `{`, `(`, `then`, `do`, `else`, `in`; no colouring until Step 4), `Preferences` (R/Quarto/Python paths dropped; shell paths come with Settings in Step 15), `BadgeToast`, `ConfettiView`, `CompletionCard` (+ `PostcardView`, `StarRow`). Not ported: REngine, RSyntax, Quarto, SPSS, labs, Workbench, onboarding, Settings window. **Content:** `Leg.placeholderAtlas` holds the 15 legs from §1 with STORY.md arrival hooks and no levels (Step 3 replaces it with `Content/`); so only Leg 0 is open and nothing is playable yet. **UI:** sidebar Road Atlas / Campfire / Garage / Logbook; the atlas is a winding tarmac road (Catmull-Rom curve, dashed centre line, faded past locked legs, a dirt spur to the optional Research Rig) with numbered stops, the van drawn in code at the current leg, a HUD (rank, miles, stars, battery, streak) and a leg panel; `SkyView` cycles day → dusk → night → dawn every 6 minutes with sun, moon, stars and mesas, and holds at dusk with Reduce Motion, when inactive, or behind other screens. Campfire and Garage are placeholders; the Logbook shows rank, stats, all badges and Postcards. 27 unit tests (Swift Testing, `scripts/test.sh`) cover unlocks, solar charge, ranks, stars, miles, badges, saving, the game model, fill answers, editor indents, Markdown and the sky. The atlas was checked by rendering the window offscreen to a PNG; it was not looked at in a live window (screen access wasn't granted).
- 2026-11-30 — Step 2: shell engine and sandbox. **Runner** (`Shell/runner.zsh job.json [result.json]`, fields documented in its header): makes `exitzero-run.XXXXXX` in `$TMPDIR` with `work/` (cwd + fixture copy), `home/` (fake HOME, `home/tmp` = TMPDIR) and read-only `sys/` (the script, preludes, mocks); `env -i` with PATH = mocks, `/opt/homebrew/bin`, system dirs; `LANG=en_US.UTF-8`, `TERM=dumb`. The script runs as a file from `sys/script.sh` (or `.zsh`), so `rm *` can't delete it; error messages are rewritten to say `script.sh`. **Sandbox profile** (generated per run; tried on this Mac first): `allow default`, then deny network, deny writes except `work/`, `home/` and `/dev/null`/`/dev/tty`, deny reading file *contents* under `/Users`, `/Volumes`, the real home, `/private/tmp` and `/private/var/folders` except the run folder, deny signals outside the sandbox, deny Apple Events, deny all service lookups except user/group lookups. An early probe with only `launchservicesd` blocked still let `/usr/bin/open -a TextEdit` launch TextEdit (I quit it straight away), which is why *all* lookups are denied now; with that, `open` and `osascript` can't reach apps and `pbcopy` fails. Setuid programs can't run sandboxed at all, so the real `sudo` and **`ps` don't work inside the sandbox** (Leg 11, Process Pines, will need a `ps` stand-in in Step 13). File metadata (whether a path exists, its size) stays readable everywhere; contents don't. Hard links and symlinks to outside files are blocked (tested). Before running anything the runner checks sandbox-exec exists, applies the profile, and confirms a test write outside the run folder is blocked; otherwise `sandbox_unavailable` and nothing runs (tested with a missing and a fake pass-through sandbox-exec). **Limits:** wall clock (the whole process group is SIGTERM'd, then SIGKILL'd), CPU time 2× + 2 s, processes = this user's current count + 128 (a Bash fork bomb dies on `fork: Resource temporarily unavailable` within half a second; nothing is left behind), 50 MB per file, 256 KB kept of stdout and of stderr (the rest is drained and counted, so 10 MB of output finishes in ~2 s). Background jobs still running 0.3 s after the script exits are killed. The run gets its own process group via a one-line `/usr/bin/perl` `setpgrp` (zsh can't do job control without a terminal); code that calls `setpgrp` itself could escape the group kill, but stays sandboxed and CPU-limited. **Capture:** stdout and stderr through FIFOs read with `zselect`/`sysread`; the interleaved log is exact for writes apart in time, but **two writes in the same instant can't be ordered** (two pipes don't say which came first), so they show stdout first. **Trace:** `set -x` with a `\x1f` marker in PS4, so trace lines are lifted out of stderr for all three shells (no BASH_XTRACEFD needed). **Final state:** an EXIT trap from `BASH_ENV` (Bash) or a `ZDOTDIR` `.zshenv` (zsh), only in the top-level shell, writes `declare -p`/`typeset -p`, functions, aliases, options and `pwd`; a replaced EXIT trap gives `state.skipped` with a reason. Exit status is preserved. **Tree snapshots** before (after setup) and after: path, type, size, octal mode, md5 for files ≤ 1 MB, link target; names go to jq NUL-separated, so newlines in names are fine. **Checks** (`Shell/checks.zsh`, all helpers from §2 plus `use_main_run` and `check_that`) run in the same kind of sandbox (plus a `runs/` folder for fresh re-runs) and report on fd 3, which re-runs of the learner's code never get, so results can't be forged; check.zsh printing anything on stderr, stopping early or reporting nothing is an internal failure. `expect_used` uses zsh's `${(Z+Cn+)}` parser and also looks inside `$(…)`, backticks and `<(…)`, even within double quotes. `call_function` sources the script with no arguments, so a level's script should guard its main code (`[[ ${BASH_SOURCE[0]} == "$0" ]]`). **Mocks** (`Shell/mocks/`): sudo (runs the command as you), open, osascript, say, caffeinate, launchctl, defaults (kept in the fake home), pbcopy/pbpaste (a clipboard file), curl/wget (no network), crontab; each logs `{cmd, args}` as JSON lines. The mock log is in the fake home, so a script could write fake entries; fine for a learning game. **Swift:** `ShellEngine` actor (`Engine/ShellEngine.swift`) writes job.json, runs `/bin/zsh runner.zsh` with a minimal environment, and decodes `ShellRunResult`; a watchdog sends SIGTERM after 5 × limit + 30 s (the runner's trap kills the group and deletes the run folder), SIGKILL 2 s later; cancelling the task does the same. `GameModel` now holds an `engine`. `Shell/` is copied into the app as `Resources/Shell/`. **Tests:** 29 new Swift tests run real shells (serialized, because the process limit is per user), including every escape attempt in this step: writing to the real home, reading `~/Documents` and dotfiles, hard/symlinks out, network (curl and `/dev/tcp`), real sudo, signalling other processes, opening/scripting apps, a fork bomb, an infinite loop, a long sleep, `exit` midway, a replaced EXIT trap, 10 MB of output, a filename with a newline, a missing or fake sandbox, and forged check results. All 56 tests pass (run three times).
- 2026-11-30 — Step 3: content format. **Loader** (`Models/ContentLibrary.swift`, ported from Sample Space): `Content/leg-NN-slug/leg.json` (id must match the folder number; name, skills, concepts, map_position, optional, briefing, postcard) and level folders inside it, in folder order. level.json keys: id (`leg-slug.level-slug`, e.g. `driveway.echo-echo`), title, summary, type, shell (default bash), miles, par (quiz default: one per question), hints, unlocks, time_limit, quiz, steps, plus new `args` and `stdin` (what Run feeds the script), `portable` (solution must also pass in Bash 3.2), `shellcheck_allow` and `glovebox` (files/ is a copy of part of the drive). Script files are `starter/solution.sh` (`.zsh` for zsh levels), `check.zsh`, optional `setup.sh` and `files/`. `Level.job(code:)` builds the `ShellJob` for a run. A leg with levels must have a postcard; empty legs may not (their postcards need numbers from content not written yet). The placeholder atlas is gone: all 15 legs now come from leg.json, and `GameModel` shows a load error on the atlas if Content can't be read. **Glovebox drive** (`scripts/make_glovebox.swift`, first version, seed 1990): 19 year folders (2005–2024 without 2020), 1–3 trips each named "YYYY - Place", each with notes.txt (nights, miles) and photos/ named four ways, plus README.txt and scripts/where.sh; 203 files, byte-identical on every run. It's written to `Content/glovebox` (committed and bundled) and only replaces a folder that is empty or already a glovebox drive. No `.DS_Store` files are stored, because git and Finder both interfere with them; levels that need them should create them in setup.sh. **Leg 0 sample levels:** Shell and Terminal (briefing, 3 questions: shell vs Terminal, zsh default since Catalina, why Bash 3.2 and Bash 5), What's on the Drive (script: `ls`, with the whole drive as files/), Echo, Echo (predict, 3 questions on word splitting, quotes and `echo -n`). Leg 0's postcard (19 years, 2020 missing) and the commands that reproduce it are in STORY.md, run through the sandbox. **Validator** (`scripts/validate_content.sh`, zsh): everything in the plan (JSON, ids, unlocks, files, solutions pass, starters don't and hit no internal checks, Predict answers match the real shell and no other choice does, ShellCheck on Bash solutions, Bash 3.2 for portable levels, glovebox copies, review.json cards with `-n` parse checks, Content/glovebox matches the generator) plus Long Haul step checks. Every run goes through the runner; if the sandbox is unavailable it stops with exit 2 and runs nothing. Checked that it catches a passing starter, a wrong Predict answer, a drifted fixture file and a missing postcard (on a mutated copy, via `EXITZERO_CONTENT`). Swift tests now also load the bundled content, compare glovebox copies, and play every solution, starter and Predict question through `ShellEngine`. 62 tests pass.
- 2026-11-30 — Step 4: script level screen (ported from Sample Space's LevelView, LessonView, OutputPanel and QuizView). Lesson on the left (Markdown, hints, the solution after a confirm), editor top right (`ShellSyntax` colours comments, strings, `$` expansions including inside double quotes, keywords and builtins only where a command goes, numbers, and `| || && ; > >> 2>&1`; same colours for Bash and zsh), output bottom right. ⌘↩ Run (free), ⇧⌘↩ Check (counts toward par), ⌘. Stop, Hint, Reset (confirm; ⌘Z undoes), Solution after the last hint (caps the attempt at one star). **Terminal** tab: stdout and stderr in arrival order, stderr in red, an exit-status badge (green 0, red otherwise, or timed out/killed/no sandbox), a note when output was cut, and a tip under each error line `ErrorExplainer` recognises; its patterns were calibrated against real messages collected from all three shells through the sandbox (e.g. Bash 5.3 says `integer expected` where 3.2 says `integer expression expected`; zsh's `[` says `']' expected`). **Files** tab: before/after merged (`FileChange`): new green, changed amber (content hash, mode, type or link target), deleted red and struck through; "Changes only" (on by default) keeps the folders they're in; a viewer shows a file's text, which the runner now returns for text files ≤ 64 KB (1 MB in all) when a job sets `capture_files`. **Trace** tab: a checkbox records `set -x` on Run. **Checks** tab: summary and each check, ⚠︎ for internal (broken-level) checks. Stars and the completion card as in Sample Space. `LevelSession` now drives `ShellEngine`; `GameModel` gained `nextLevel(after:)` and `replaceTop(with:)`. **Pulled forward from Step 8:** the quiz pane (Briefing and Predict), including running a Predict question's code in the level's shell once answered, because two of Leg 0's three levels are quizzes and the unlock chain starts with one; without it nothing after Leg 0's first level could be opened. Step 8 still owns Breakdown polish, Finder Translate and the Inspection tab. Checked by tests (a script level played Run → Check to three stars, a failing check, trace on, a Predict answer showing the real output, colouring, every error tip, file changes) and by rendering the level screen offscreen to PNG; not yet looked at in a live window. 72 tests pass (the error-tip test runs 18 cases).
- 2026-11-30 — Step 5: progress and game systems. Most of the model came over in Step 1 (saved `DriverProgress` with drafts, miles, ranks, stars, solar charge and streak, unlocking, completion card, confetti, badge toasts); this step wired the rest. **Run-based badges** (`Badge.earnedFromRun`), checked on the clearing Check: First Pipe (the code has a real `|` token, found with `ShellSyntax`, so `||` or a pipe in a string or comment doesn't count); Exit Zero (the script exited 0 and so did every `run_script` the checks did, at least one); Spaces in Filenames Survivor (one of those runs had an argument with a space, and all passed); Clean Inspection (a Long Haul cleared with a passing ShellCheck check); and any badge a level's checks ask for with the new `badge ID` helper (that's how Safe Hands will be awarded, by the levels that test a dry run first). To make this possible `run_script` now reports each run's arguments, status and exit to the runner (new `reruns` and `badges` fields in result.json; these records aren't checks). **Logbook** (ported from the Pilot Profile): rank card with miles to the next rank, house battery gauge and streak with a four-week day grid, Postcards recovered (locked ones say which leg to complete), all badges with dates, progress per leg, and Reset All Progress (confirmation; can't be undone). Rank thresholds are still placeholders; Step 6 tunes them to the new content. 77 tests pass; the Logbook was not looked at in a window.
- 2026-11-30 — Step 6 (all but the data bank): 25 levels in Legs 0–2, all passing `scripts/validate_content.sh` (solutions pass, starters don't, every Predict answer matches real Bash, Bash solutions ShellCheck-clean; 46 sandboxed runs). **The Driveway (7):** Shell and Terminal, What's on the Drive (`ls`), Echo Echo (predict), Where Am I? (`pwd`, `cd`), Options and Arguments (`wc -c`), Help Yourself (briefing: `man`, BSD `ls --help` fails, Tab, history), Read the README (`cat`). **Cubby Hollow (9):** Paths (briefing), Up and Down (`cd` with a quoted path, `cd ../..`), Hidden Files (`ls -a`), Make a Home (`mkdir -p`, `touch`), Copy and Move, rm Carefully (setup.sh makes junk; `rmdir`; `rm -rf` not allowed), Find It, What Is It? (`du -sh`, `file`), Which Folder? (predict). **Pipeline Pass (9):** Three Streams (briefing), Count the Stops (first pipe), Head and Tail, Cut a Column, Sort and Uniq, Into a File (`>` then `>>`), Errors Elsewhere (`2>`), Where Does It Go? (predict: `2>/dev/null` and `$?`, `uniq` without `sort`), The Most Visited Town (`tail -q -n +2 receipts/*.csv | cut | sort | uniq -c | sort -rn | head -1`). **Glovebox drive, second version:** adds `.campsites.txt` (hidden) and `receipts/fuel-YYYY.csv`, drawn after everything else so earlier files didn't change; three date formats and CRLF in fuel-2016.csv are planted for the Badlands. **Levels can now use the whole drive** with `"files": "glovebox"` instead of keeping a copy in `files/` (a copy per level would have meant ~200 files × 20 levels in the repo; the validator re-running every solution still catches a drive change that breaks a level). New check helper `expect_pwd FOLDER`; fixed a quoting bug in checks.zsh that made `--regex` and exact-match checks misbehave when the output was empty (found by the validator: a comment-only starter passed). The Terminal tab now shows `man`'s bold and underline as plain letters. **Story:** postcards for Legs 1 (The First Summer: 2005 - Badlands) and 2 (The Home Pump: Kanab, 39 of 176 receipts, 44 towns), with their commands in STORY.md. A first draft of one Predict question was wrong (it assumed stderr showed in the compared output); the validator caught it and it was replaced. **Ranks** pegged: Navigator 400 (Driveway 440 with every star), Driver 1,700 (Legs 0–2 1,880); the higher ranks stay provisional. Two levels allow ShellCheck SC2164 (`cd` without `|| exit`), which comes up at Shebang Springs. 77 tests pass.
- 2026-12-01 — Step 6 finished: the **data bank** starts with `Content/data-bank/gasoline-weekly.csv`, FRED series GASREGW (US Energy Information Administration weekly US average retail price of regular gasoline, dollars per gallon, 1990-08-20 to 2026-11-23, 1,893 weeks; US public domain, FRED citation in the README), downloaded on Christopher's approval and kept byte-for-byte as published, including six empty weeks (1990-12-10 to 1991-01-14). The other candidates in §2 (NPS visitation, scenic byways) weren't needed yet. New level **Price Peak** (`pipeline-pass.price-peak`, folder 09; The Most Visited Town moved to folder 10, id unchanged): `tail -n +2 gasoline-weekly.csv | sort -t, -k2 -n | tail -n 1`. Levels list data-bank files they copy with `"data_bank": [...]`; the validator and a new Swift test fail if a copy drifts from the bank. Legs 0–2 now have 26 levels. 78 tests pass.
- 2026-12-01 — Step 7: terminal levels, the Garage framework, the Expansion Engine and the Pipeline Garage. **Terminal levels:** the runner has a `"mode": "terminal"`: a sandboxed `<shell> -s` that reads commands from the runner's stdin and writes straight to its stdout/stderr until it exits or the runner is stopped (same sandbox and limits, a 10-minute CPU cap, no wall clock). `TerminalSession` sends each command base64-encoded and `eval`ed with `</dev/null` (so quotes and half-finished lines can't derail the shell and `cat` can't eat the next command), then a marker carrying `$?` and `$PWD` on stdout and one on stderr; the command is done when both arrive. The prompt shows the folder relative to the drive (`glovebox/2019 $`); ↑/↓ walk the history; commands over 3× the level's time limit are interrupted automatically; Reset starts a fresh shell on a fresh copy. **Ctrl-C** is SIGUSR1 to the runner, which sends SIGINT to the shell's children but not to the shell: a shell reading commands from a pipe (Bash especially) quits on SIGINT and would lose its variables and folder. Testing this found that **every sandboxed process had SIGINT ignored**, because zsh ignores SIGINT/SIGQUIT for background jobs in a non-interactive script and the ignore is inherited through exec; the perl launcher now resets both to default (also in script runs and checks' reruns, so Leg 11's signal lessons will behave like a real terminal). **Check on a terminal level replays** the commands that finished (not interrupted ones), each `eval`ed the same way, in a fresh one-shot run, and gives the checks the typed history (new job field `history` → `expect_history`). A Terminal level's `solution.sh` is the commands to type, one per line. New level **At the Prompt** (`cubby-hollow.at-the-prompt`, Leg 1 #10). **Garage framework** (ported from Sample Space's labs): `GarageTool` with named readings, `garage` {tool, settings, goals} in level.json, goals as conditions on readings that latch, two stages (tool, then "now do it in the shell", locked until every goal is reached or the level was cleared before), the loader rejecting goals that name a reading the tool doesn't have. The Garage screen opens the built tools for free play and lists the rest as coming. **Expansion Engine** (`Garage/Expansion.swift`): Bash's stages in order (brace; tilde, parameter and arithmetic; word splitting; pathname expansion; quote removal) on a teaching subset (`{a,b}`, `{1..3}`, zero-padding, steps, `~`, `$x`, `${x}`, `${#x}`, `${x:-d}`, `${x-d}`, `$((…))`, `*` `?` `[…]` with the dot rule and byte-order sorting); anything else (command substitution, `$@`, pipes, other `${…}` forms, nested braces) is named as not simulated. An **Ask Bash** button runs the same line in the sandbox and shows real Bash's argument list. A test runs 50 lines through both and they all agree. Two things that test found: APFS is case-insensitive, so `touch b.jpg B.jpg` makes one file; and in Bash 5.3 reassigning `HOME` in a script didn't change what `~` expanded to, so the comparison maps the sandbox's home onto the tool's. **Pipeline Garage**: stages run for real in the sandbox on a copy of the glovebox drive, each on the saved output of the one before, with every stage's stdout and stderr shown; readings `stages`, `lines`, `matches_target` (against a target pipeline in the settings), `errors`. New level **In the Pipeline Garage** (`pipeline-pass.pipeline-garage`, Leg 2 #6; later folders renumbered, ids unchanged). The Expansion Engine gets its first level with Quote Canyon in Step 9. Checked by tests (a live Bash session keeps variables and folder, Ctrl-C ends `sleep 30` with 130 and the shell lives on, ↑/↓, a terminal level checked by replay, the Pipeline Garage on real commands, Ask Bash) and by rendering both Garage tools and the terminal level offscreen; not used in a live window. Legs 0–2 now have 28 levels. 89 tests pass.
- 2026-12-01 — Step 8: the remaining level types. Briefing and Predict quizzes (including running a Predict question's code in the real shell once answered) were already done in Step 4. **Inspection tab:** after every Run and Check the code is inspected in the background: Bash and Bash 3.2 code by ShellCheck 0.11 (`--format=json1 --severity=style`), zsh code by `zsh -n` (ShellCheck doesn't understand zsh). Both run **inside the sandbox**, reading the code from stdin, so nothing runs the code and nothing reads it outside the sandbox. Each finding shows its line, its SC code (linked to the ShellCheck wiki) and a one-line plain-English reason for 33 common codes (`ShellCheckReasons`), falling back to ShellCheck's own message. ShellCheck 0.11 no longer reports SC2002 (useless `cat`) by default. **Finder Translate:** `finder` {folder, items, steps} in level.json, drawn natively at `{gui}` in lesson.md as numbered cards, each a small Finder window after that step (select, new folder, move, copy, rename, trash, duplicate, open) with the action as a badge; nothing touches the real Finder. New level **From Finder to Shell** (`cubby-hollow.finder-translate`, Leg 1 #11). **Breakdown:** the red bar now also points at the Inspection tab; the validator requires a non-empty broken starter. New level **The Wrong Town** (`pipeline-pass.wrong-town`, Leg 2 #9; a pipeline that runs without error but counts the header and sorts ascending; later folders renumbered, ids unchanged). The validator checks `finder` objects and Breakdown starters; the loader rejects unknown Finder actions. Legs 0–2 now have 30 levels. 94 tests pass.
- 2026-12-01 — Step 9: 28 levels in Legs 3–5, all passing `scripts/validate_content.sh` (58 levels and 118 sandboxed runs in all). Every shell behaviour a quiz states was first run in the sandbox (e.g. Bash 5.3 `[ "10" \> "9" ]` is false, `[ -n $x ]` with empty `x` is true, `set -e` ignores a failing `if` test, the Mac's `ls` exits 1 for a missing file and `grep` 2 for an unreadable one, zsh stops a whole script at `[ a == a ]` with `= not found`, macOS `basename` given several words prints each). **Quote Canyon (10):** Variables, Three Kinds of Quote (briefing), Quote It? (predict, incl. zsh not splitting), Spaces Break Things (breakdown), Command Substitution (and `$((count))` to strip BSD `wc` padding), Whole Numbers Only (Bash integer arithmetic; zsh does decimals), In the Expansion Engine (garage: 5 arguments from braces, `$trip` unsplit, a glob, Ask Bash; hand-off `mkdir day{1..5}`), Globs (quoted path, bare `*`, `printf '%s\n'`), printf (predict), Save for Later (single quotes open `favourites/$ave for later`). **Shebang Springs (9):** Anatomy of a Script (briefing), Permission Denied (terminal: run where.sh, `ls -l`, `chmod +x`), Your Own Script, Arguments, All the Arguments (`"$@"`, empty arguments kept), Exit Status (predict), Read It Raw (`read -r` with backslashes on stdin), Strict Mode (predict: `-e`, `-u`, `pipefail`), where.sh Fixed (breakdown: shebang and `"$PWD"` inside `$( )`). **Fork Junction (9):** Conditions Are Commands (briefing, incl. the zsh `==` trap), Is It There? (`[ -f ]`), True or False? (predict), How Far? (`(( ))`, if/elif/else, boundaries), And, Or, Three Ways to Rate (`case`), Unary Operator Expected (breakdown), [[ ]] in zsh (predict run in zsh), The Best Campsite (the `while read` loop is given, since loops are Leg 6; the learner writes the `case`). **Glovebox drive, third version:** `favourites/` with awkward names (spaces, `$`, brackets, parentheses, an apostrophe) and `campsites.txt` (25 campsites rated as N/5, N/10 or stars; only Muley Point scores 10), drawn from a second generator (seed 2009) so nothing earlier changed; where.sh gained a comment naming the 2011 Death Valley trip it was written for. **Story:** postcards for Legs 3 (Spider Rock, Canyon de Chelly), 4 (where.sh works: 2011 - Death Valley) and 5 (Muley Point, the only 10 of 25), with commands in STORY.md. Three levels allow one ShellCheck note each where the code is deliberate (SC2012 counting with `ls`, SC2016 single quotes keeping `$`, SC2164 bare `cd` at the prompt). Ranks re-pegged: Driver 2,200 (Legs 0–2 2,370 with every star), Mechanic 4,400 (Legs 0–5 4,760); Road Captain and Shell Nomad stay provisional. 94 tests pass.
- 2026-12-01 — Step 10: five more Garage tools (`Garage/GarageTools2.swift`, views in `Views/Garage/GarageToolViews2.swift`). Three are worked out in Swift and **tested against real Bash** in the sandbox: **Permissions Panel** (nine switches, octal, symbolic and the `ls -l` column kept in step; matches `chmod N; ls -l` for 8 modes), **Redirection Plumbing** (`{ echo out; echo err >&2; }` with redirections applied left to right after the pipe is connected; a step-by-step table of where fd 1 and 2 point; matches Bash for 20 combinations, including `2>&1 > f` vs `> f 2>&1` and pipes), **Exit Code Junction** (`&&`, `||`, `;`, `!` and `set -e`; which commands run and the final `$?`; matches Bash for 20 chains, including `set -e` firing only for the last command of an and-or list). Two **ask the real shell** on every change (debounced), with the learner's pattern passed on stdin so nothing typed becomes code: **Glob Garden** (Bash or zsh, Bash `globstar`; no-match behaviour shown: Bash passes the pattern on, zsh stops with `no matches found`) and **Regex Road Signs** (`grep` BRE, `grep -E` ERE, or a zsh pattern via `[[ $line == ${~pat} ]]`; matched pieces highlighted from `grep -o -n`). Writing the Glob Garden test showed that **Bash and zsh sort glob results by the `en_US` locale's collation** (`_x 1 a B c Z`), not byte order, which the Expansion Engine had assumed; it now uses locale collation, and its Bash comparison test gained mixed-case and underscore files. Scored Garage levels with a shell hand-off: **Redirection Plumbing** (Pipeline Pass #9: `ls receipts nowhere > all.txt 2>&1`), **Glob Garden** (Quote Canyon #9: `printf '%s\n' photos/*.[jJ][pP]*[gG]`), **Permissions Panel** (Shebang Springs #4: `chmod 755` / `chmod 600`), **Exit Code Junction** (Fork Junction #6: `[ -f README.txt ] && … || …`); later folders renumbered, ids unchanged. Regex Road Signs' level arrives with Leg 8 (Sed & Awk Badlands) in Step 11, since that leg doesn't exist yet. The Garage screen opens all seven built tools. 101 tests pass; the new tools were not looked at in a live window.

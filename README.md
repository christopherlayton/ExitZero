# Exit Zero

**A macOS game for learning the command line and shell scripting in Bash and zsh.**

![Exit Zero's icon: a camper van on a desert road under a #! sign](ExitZero/Assets.xcassets/AppIcon.appiconset/icon_256x256@2x.png)

You've just bought the *Shebang*, a tired 1990s camper van, from Mags Lund. She left you the
keys, the van's old laptop, and the **glovebox drive**: twenty years of road trips in folders,
with photos named every which way, fuel receipts in three date formats, and a crate of
half-finished shell scripts. Her note on the steering wheel says everything you need to find her
favourite places is on the drive, and the laptop only speaks shell.

Each stop on the road teaches a shell skill. You write real commands and scripts, and they run in
**real Bash or zsh** on your Mac, inside a sandbox. Exit Zero then checks what your code actually
did. Each leg you finish recovers one of Mags's postcards.

## Who it's for

People who want to be comfortable at the Terminal prompt and able to write scripts they'd trust
with their own files. You don't need to know anything about the shell to start. By the end
you'll have written option parsing, dry runs, logging and tests.

It teaches the tools as they are on a Mac: macOS's own BSD versions of `sed`, `awk`, `ls` and the
rest, with notes where the GNU versions on Linux differ. Lessons say when Bash and zsh behave
differently.

## The road

Fourteen legs, from the first prompt to a script that rebuilds Mags's whole route:

| Leg | What you learn |
|---|---|
| The Driveway | The prompt, commands, options and arguments, `ls`, `cd`, `man` |
| Cubby Hollow | Paths, hidden files, making, copying, moving and safely removing files, `find` |
| Pipeline Pass | Standard input, output and error, pipes, redirection, `sort`, `uniq`, `cut` |
| Quote Canyon | Variables, the three kinds of quote, `$(…)`, arithmetic, globs, `printf` |
| Shebang Springs | Your own scripts: the shebang line, `chmod +x`, arguments, exit status, strict mode |
| Fork Junction | `if`, tests, `&&` and `\|\|`, `case` |
| Switchback Ridge | Loops, reading files line by line, names with spaces |
| Function Falls | Functions, `local`, libraries with `source`, cleaning up with `trap` |
| Sed & Awk Badlands | Regular expressions, `grep -E`, `sed`, `awk`, sorting by column |
| Parameter Plains | Arrays, associative arrays, `${…}` tricks, what Bash 3.2 can't do |
| Dotfile Harbor | `.zshrc` and friends, aliases, your prompt, zsh glob qualifiers, `zmv` |
| Process Pines | Background jobs, `wait`, `kill`, signals, subshells, `export` |
| Mac Mesa | macOS's own commands: `open`, the clipboard, `plutil`, `sips`, cron and launchd |
| The Coast | Robust scripts: usage messages, `getopts`, logging, dry runs, tests |

The Coast ends with two **Long Hauls**, bigger scripts checked in steps, and the finale, *The
Whole Shebang*.

There are 134 stops of several kinds: scripts to write, live terminal sessions, broken scripts to
fix, "predict the output" questions, short briefings, Garage tools, and Finder-to-shell
translations.

## Around the road

- **Run and Check.** Running your code is free, as often as you like. Check tests it. Clear a
  stop within its par number of Checks, without hints, for all three stars.
- **What your code did.** After each run you can see its output, the files it changed, a trace of
  each command as it ran, and ShellCheck's notes in plain English.
- **The Garage.** Ten interactive tools that show the shell's hidden steps: how a line is
  expanded, where output goes, which command a name runs, what a cron line means, and more. Most
  of them either ask the real shell or were tested against it.
- **The Campfire.** Quick review cards on what you've cleared, spaced out so they stick.
- **The Scratch Camp.** A free shell and script editor, unscored, working on a copy of a folder
  of your own.
- **The Logbook.** Your rank, miles, badges, streak and postcards.

## Your files are safe

Every piece of code you write runs inside macOS's sandbox (`sandbox-exec`), in a throwaway folder
with a pretend home folder:

- It has no network access.
- It can't read or change your own files. The Scratch Camp works on a copy.
- Commands that would reach outside, like `open`, `say`, `osascript` and `sudo`, are stand-ins
  that only record what you asked them to do.
- Every run has limits on time, processes and file size.

If the sandbox isn't working, Exit Zero refuses to run any code at all. It never falls back to
running it unprotected.

## What you need

- A Mac with Apple silicon, running macOS 15 or later.
- **Bash 5** and **ShellCheck** from [Homebrew](https://brew.sh):

  ```bash
  brew install bash shellcheck
  ```

  macOS already includes zsh, Bash 3.2 (`/bin/bash`), `jq` and `sandbox-exec`.

When you first open the app, a short welcome tour checks that everything is in place and says how
to fix anything that's missing. If your shells live somewhere else, you can point Exit Zero at
them in Settings.

## Download

The installer for the latest version is on the [Releases page](https://github.com/christopherlayton/ExitZero/releases/latest).

The installer isn't signed or notarized by Apple, so macOS blocks it the first time. To install it:

1. Double-click `ExitZero-<version>.pkg`. macOS says it can't verify it. Click **Done**.
2. Open **System Settings ▸ Privacy & Security**, scroll down, and click **Open Anyway** next to
   the message about ExitZero.
3. Follow the installer. Exit Zero goes into your Applications folder.

If you'd rather not do that, build it yourself instead.

## Build it

You need Xcode with Swift 6 and
[XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`). The scripts expect
Xcode at `/Applications/Xcode-beta.app`; change `DEVELOPER_DIR` in them if yours is elsewhere.

```bash
scripts/run.sh
```

That builds the app and opens it. To make an installer that puts Exit Zero in your Applications
folder:

```bash
scripts/package.sh
```

The package is written to `build/ExitZero-<version>.pkg`.

## For contributors

| File or folder | What it is |
|---|---|
| `PLAN.md` | The design, architecture, safety model and curriculum, the build steps, and a decisions log |
| `STORY.md` | The story, its rules, and the commands that reproduce every number in it |
| `Content/` | The levels, one folder per leg, and the generated glovebox drive |
| `Shell/` | The sandboxed runner, the check helpers and the stand-in commands |
| `CLAUDE.md` | Notes for Claude when working in this project |

- `scripts/test.sh` runs the unit tests.
- `scripts/validate_content.sh` checks every level: solutions pass, starters don't, Predict
  answers match the real shell, and Bash solutions are ShellCheck-clean.

Exit Zero is a sister app to Sample Space, a game for learning R and statistics, and is built the
same way.

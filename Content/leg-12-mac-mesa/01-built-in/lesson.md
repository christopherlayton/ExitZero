# Built Into the Mac

The van's laptop is a Mac, and macOS comes with commands no other Unix has:

| Command | What it does |
|---|---|
| `open FILE`, `open -a App FILE`, `open URL` | open things as Finder would |
| `pbcopy`, `pbpaste` | the clipboard, as standard input and output |
| `say "text"` | speak |
| `osascript -e '…'` | run AppleScript: notifications, dialogs, other apps |
| `defaults read/write DOMAIN KEY` | app preferences |
| `plutil` | read, check and edit property lists (`.plist`) |
| `sips` | image size, format, resizing |
| `mdfind`, `mdls` | Spotlight search and metadata |
| `caffeinate` | keep the Mac awake while something runs |
| `launchctl` | launchd, which starts and schedules jobs |

**Inside Exit Zero**, the ones that would reach outside the sandbox (`open`, `pbcopy`,
`pbpaste`, `say`, `osascript`, `defaults`, `caffeinate`, `launchctl`, `crontab`, and
`mdfind`, which needs Spotlight) are **stand-ins**: they record what you asked, keep any
data in your fake home folder, and touch nothing real. `plutil` and `sips` only work on
files, so they're the real thing.

Answer the questions to carry on.

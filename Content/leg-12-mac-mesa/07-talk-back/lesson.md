# Talk Back

A long script can tell you when it's done. `say` speaks, and AppleScript, through
`osascript -e`, can show a notification:

```bash
say "Backup finished"
osascript -e 'display notification "Backup finished" with title "Van"'
```

The AppleScript goes in single quotes so its own double quotes reach `osascript` intact.
(Both are stand-ins here: nothing speaks and nothing pops up.)

## Your turn

Say `We made it`, then show a notification with the text `We made it` and the title
`Shebang`.

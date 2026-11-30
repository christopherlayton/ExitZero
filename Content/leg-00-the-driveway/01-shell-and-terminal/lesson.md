# Shell and Terminal

Mags's old laptop boots straight to a window with a blinking cursor:

```
driver@shebang ~ %
```

That line is a **prompt**. Two programs are working together here:

- **Terminal** is the app: it draws the window, shows text, and passes on what you type.
- The **shell** is the program inside it that reads each line you type, works out what it means, and runs it. Then it prints a new prompt and waits.

So when you type `ls` and press Return, the shell finds a program called `ls`, runs it, and Terminal shows what it prints.

## Which shell?

A Mac comes with more than one shell:

| Shell | Where | Notes |
|---|---|---|
| zsh 5.9 | `/bin/zsh` | The default for new accounts since macOS Catalina (10.15). The prompt usually ends in `%`. |
| Bash 3.2 | `/bin/bash` | From 2006. Apple stopped here because Bash 4 and later use the GPLv3 licence. |
| Bash 5 | `/opt/homebrew/bin/bash` | Installed with Homebrew. Most scripts you find online are written for Bash. |

In this game, **scripts run in Bash 5** unless a level says otherwise, because Bash is what most scripts are written in. **zsh** is the shell you type into every day on a Mac, so lessons point out where the two differ, and one whole leg (Dotfile Harbor) is about zsh.

> zsh note: a Bash prompt usually ends in `$`; zsh's ends in `%`. Both mean "ready for a command".

Answer the questions on the right to get going.

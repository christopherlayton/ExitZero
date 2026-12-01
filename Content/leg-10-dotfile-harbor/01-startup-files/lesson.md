# Startup Files

The laptop in the van still has Mags's shell set up the way she liked it. Her dotfiles
(files whose names start with a dot, hidden from `ls`) are on the drive in `laptop/`.

zsh reads these from your home folder (or from `$ZDOTDIR` if that's set):

| File | Read by | Good for |
|---|---|---|
| `.zshenv` | every zsh, scripts too | `EDITOR`, other exported variables |
| `.zprofile` | login shells | `PATH` changes |
| `.zshrc` | interactive shells | aliases, the prompt, `setopt`, completion |
| `.zlogin` | login shells, after `.zshrc` | rarely needed |

A **login** shell is the first one of a session; on a Mac, every new Terminal window is
one. An **interactive** shell is one you type at. A script is neither.

Bash has its own: `.bash_profile` for login shells and `.bashrc` for the others. macOS
used Bash until 2019, so many Macs still have an old `.bash_profile` lying around, like
Mags's.

To try a dotfile without touching your own, point zsh somewhere else:
`ZDOTDIR=/some/folder zsh -i -c 'alias'`.

Answer the questions to carry on.

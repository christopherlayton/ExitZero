# Your Prompt

zsh's prompt lives in `PROMPT` (also called `PS1`). Percent codes are filled in each time:

| Code | Shows |
|---|---|
| `%~` | the current folder, with your home as `~` |
| `%1~` | just its last part |
| `%n` | your user name |
| `%m` | the computer's name |
| `%#` | `%`, or `#` when you're root |
| `%F{yellow}…%f` | colour |

Mags's is `PROMPT='%F{yellow}%1~%f %# '`.

## Your turn

Add a line to `~/.zshrc` that sets the prompt to the last part of the folder, a space, `%#`
and a space. In a folder called `work` it looks like `work % `. The Check starts a new
interactive zsh and prints the prompt with `print -P`.

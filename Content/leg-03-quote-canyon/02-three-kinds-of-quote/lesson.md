# Three Kinds of Quote

Quotes tell the shell to treat characters as plain text instead of as instructions.

| Write | What happens |
|---|---|
| `'…'` single quotes | Everything inside is plain text. `'$trip'` is the five characters `$trip`. |
| `"…"` double quotes | Spaces and `*` are plain text, but `$name`, `$(…)` and `\` still work. |
| `\x` backslash | Only the next character is plain text: `my\ notes.txt`. |

The quotes themselves are removed before the command runs: `echo "hi"` gives `echo` the
two letters `hi`, not the quotes.

**Rule of thumb:** put double quotes around anything that holds a variable: `"$trip"`.
You'll see why in the next few stops.

> zsh note: the quotes mean the same in zsh. zsh is gentler with *unquoted* variables (it
> doesn't split them at spaces), but quoting is still the safe habit, and it's needed in Bash.

Answer the questions to carry on.

# Parameter Expansion

Mags named files the way most of us do: `2019 - Utah (final) FINAL.txt`. Before reaching
for `sed`, look at what the shell can do to a variable on its own, inside `${…}`:

| You write | You get (with `f="2019/notes.final.txt"`) |
|---|---|
| `${f}` | the value, `2019/notes.final.txt` |
| `${#f}` | its length, `20` |
| `${f#*/}` | the shortest `*/` cut from the front: `notes.final.txt` |
| `${f##*/}` | the longest cut from the front: `notes.final.txt` (here the same) |
| `${f%.*}` | the shortest `.*` cut from the end: `2019/notes.final` |
| `${f%%.*}` | the longest cut from the end: `2019/notes` |
| `${f/final/FINAL}` | the first `final` replaced |
| `${f//o/0}` | every `o` replaced |
| `${x:-default}` | `default` if x is unset or empty (x isn't changed) |
| `${x:=default}` | the same, and x is set to it |

A way to remember which is which: on a US keyboard `#` is left of `$` and `%` is right of
it, so `#` trims the front and `%` the back.

> zsh note: all of these work the same in zsh, which adds more of its own (like `${f:t}`
> for the last part of a path). Bash 4 and later also have `${f^^}` and `${f,,}` for upper
> and lower case; macOS's `/bin/bash` 3.2 doesn't.

Answer the questions to carry on.

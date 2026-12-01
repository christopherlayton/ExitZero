# zsh Counts from One

Arrays are where Bash and zsh differ most:

| | Bash | zsh |
|---|---|---|
| first element | `${a[0]}` | `$a[1]` |
| number of elements | `${#a[@]}` | `$#a` |
| every element | `"${a[@]}"` | `$a` (or `"${a[@]}"`) |
| associative arrays | `declare -A` (Bash 4+) | `typeset -A` |

A script that's meant for both should say which shell it wants in its first line, and
use `"${a[@]}"`, which works in both. Predict each in **zsh**.

# No `declare -A` in 3.2

The visits script works with Homebrew's Bash 5. Run it here, with macOS's own `/bin/bash`
(3.2, from 2007), and it breaks: `declare: -A: invalid option`. Bash 3.2 has no
associative arrays, no `${x,,}`, no `mapfile`, and no `${a[-1]}`.

## Your turn

Rewrite it so it works in Bash 3.2 and prints exactly what it printed before. A pipeline
can do the counting: print each place, then `sort | uniq -c`.

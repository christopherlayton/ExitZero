# Conditions Are Commands

Mags's notes rate campsites three different ways, so you'll need a script that makes
decisions. In the shell, **a condition is just a command**: `if` runs it and checks its
exit status.

```bash
if grep -q Kanab notes.txt; then
  echo "Kanab is in there"
else
  echo "No Kanab"
fi
```

The most common condition is **`[ … ]`**, also called `test`: a command that checks
something and exits 0 (true) or 1 (false).

| Test | True when |
|---|---|
| `[ -f FILE ]` | FILE exists and is a file |
| `[ -d DIR ]` | DIR is a folder |
| `[ -z "$x" ]` | `$x` is empty |
| `[ "$a" = "$b" ]` | the strings are equal |
| `[ "$n" -gt 5 ]` | the number is greater than 5 (`-lt`, `-eq`, `-ge`, …) |

**`[[ … ]]`** is Bash and zsh's newer version: no word splitting inside, and `==` can match
patterns like `Big*`.

Answer the questions to carry on.

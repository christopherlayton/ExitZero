# Functions

Mags's scripts repeat themselves. A **function** gives a few commands a name:

```bash
nights() {
  local trip=$1
  grep '^Nights:' "$trip/notes.txt" | cut -d' ' -f2
}

nights "2019/2019 - Black Hills"
echo "That's $(nights "2019/2019 - Black Hills") nights."
```

- Arguments arrive as `$1`, `$2`…, `"$@"` and `$#`, as for a script.
- **Output** (what it prints) is the result; capture it with `$( )`.
- **`return N`** sets the exit status: 0 for yes or success, anything else for no.
- **`local`** keeps a variable inside the function.

> zsh note: functions work the same in zsh (zsh also accepts `function name { … }`).

Answer the questions to carry on.

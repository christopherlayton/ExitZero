# Command Substitution

**`$(command)`** runs a command and puts what it printed right there in the line:

```bash
today=$(date +%A)
echo "It's $today."
```

The output's final newline is dropped, so it slots neatly into a sentence.

One Mac quirk: `wc` pads its numbers with spaces on the left (`       2`). Inside
`$(( … ))`, arithmetic, spaces don't matter, so `$((count))` gives back a plain `2`.

## Your turn

Print `Mags took N trips in 2019.`, where N is the number of trip folders in `2019`,
counted by a command (not typed in).

> zsh note: `$( … )` works the same in zsh. The old form with backticks, `` `command` ``,
> also works in both, but doesn't nest; prefer `$( … )`.

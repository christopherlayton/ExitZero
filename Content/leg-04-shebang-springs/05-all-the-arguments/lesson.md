# All the Arguments

**`"$@"`** (with the quotes) means "every argument, each kept as one word". It's how a
script passes its arguments on:

| Write | With `"Big Sur" Moab` you get |
|---|---|
| `"$@"` | `Big Sur`, `Moab` (two words) |
| `$@` or `$*` | `Big`, `Sur`, `Moab` (split at spaces) |
| `"$*"` | `Big Sur Moab` (one word) |

## Your turn

Print each argument in square brackets on its own line, keeping spaces inside arguments:

```text
[Big Sur]
[Death Valley]
[Moab]
```

> zsh note: in zsh, `$@` without quotes isn't split, but `"$@"` is right in both shells.

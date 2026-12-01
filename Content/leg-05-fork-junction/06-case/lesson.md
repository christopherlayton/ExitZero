# Three Ways to Rate

Mags rated campsites three ways over the years: `4/5`, `7/10`, and stars like `***`. A
**`case`** statement picks a branch by matching patterns (the same globs as file names):

```bash
case "$answer" in
  y|yes) echo "Going" ;;
  n*)    echo "Staying" ;;
  *)     echo "Pardon?" ;;
esac
```

The first pattern that matches wins; `*)` catches everything else; each branch ends `;;`.

## Your turn

`$1` is one rating. Print it as a whole score out of 10:

| Rating | Score |
|---|---|
| `4/5` | 8 (double it) |
| `7/10` | 7 |
| `***` | 6 (two points a star) |
| anything else | print `unknown rating` and exit 1 |

> A star in a `case` pattern is a wildcard. To match a real `*`, quote it or put a
> backslash before it: `\**)` means "a star, then anything".

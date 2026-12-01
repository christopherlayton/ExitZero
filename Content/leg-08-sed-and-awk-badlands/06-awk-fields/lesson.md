# awk Fields

**`awk`** reads lines, splits each into fields, and runs a little program on them. With
`-F,` the fields are separated by commas:

```bash
awk -F, '{ print $2 }' file           # the second field of every line
awk -F, 'NR > 1 { print $2, $6 }' f   # skip line 1 (NR is the line number)
```

Inside awk, `$2` is a field, not a shell variable, so the program goes in **single quotes**.
Strings and fields printed next to each other are joined.

## Your turn

For every 2019 receipt, print the town and what was paid, like `Kanab: $55.90`.

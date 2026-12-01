# Glob Qualifiers

zsh lets you filter and sort a glob with a **qualifier** in brackets at the end:

| Glob | Matches |
|---|---|
| `*(/)` | folders |
| `*(.)` | plain files |
| `*(.L+10)` | files over 10 KB |
| `*(.om)` | files, newest first (`m` is modification time) |
| `*(.OL)` | files, biggest first |
| `*(.om[1,5])` | the five newest |
| `*(On)` | everything, reverse name order |
| `*(N)` | nothing at all if nothing matches, instead of an error |

In Bash you'd need `find`, `ls -t` or `sort` for these. Predict each in zsh.

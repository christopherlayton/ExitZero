# Editing in Place

`sed -i` edits a file where it is instead of printing the result. Here the Mac and Linux
differ:

| | Mac (BSD sed) | Linux (GNU sed) |
|---|---|---|
| no backup | `sed -i '' 's/a/b/' f` | `sed -i 's/a/b/' f` |
| keep `f.bak` | `sed -i .bak 's/a/b/' f` | `sed -i.bak 's/a/b/' f` |

On a Mac, `sed -i 's/a/b/' f` takes `'s/a/b/'` as the backup suffix and then fails. Editing
in place can't be undone, so try the command without `-i` first.

## Your turn

Copy `receipts/fuel-2019.csv` to `utah.csv`, then, in place, change every `,UT,` in
`utah.csv` to `,Utah,`.

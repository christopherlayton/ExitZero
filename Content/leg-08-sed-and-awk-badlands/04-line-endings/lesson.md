# Windows Line Endings

Windows ends lines with two characters, `\r\n`; Unix with just `\n`. Mags's 2016
receipts were saved on Windows, so every line ends in an invisible `\r`, which gets glued
to the last field (`55.90\r`) and breaks comparisons. `cat -v` shows it as `^M`.

**`sed 's/PATTERN/REPLACEMENT/'`** edits each line as it streams past:

```bash
sed 's/,UT,/,Utah,/' file        # first match on each line
sed 's/,UT,/,Utah,/g' file       # every match
```

The Mac's BSD `sed` doesn't understand `\r` inside a pattern (GNU `sed` does). Bash's
`$'…'` quotes do: they turn `\r` into the real carriage return before `sed` sees it.

## Your turn

Write `fuel-2016-unix.csv`: the 2016 receipts with Unix line endings.

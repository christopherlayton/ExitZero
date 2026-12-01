# Cut a Column

**`cut`** keeps some columns of each line and drops the rest:

```bash
cut -d, -f2 file.csv      # delimiter is a comma; keep field 2
cut -d, -f2,4 file.csv    # fields 2 and 4
```

`cut` is simple: it splits at every delimiter, so it can't cope with CSV files that have
commas inside quoted values. Mags's receipts don't, so `cut` is fine here. (The Sed & Awk
Badlands deal with messier files.)

## Your turn

Print the town of every 2019 fuel stop, one per line, without the header.

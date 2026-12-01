# Line by Line

`read` can split a line into several variables. Set **`IFS`** (the field separator) to a
comma just for the `read`, and each field lands in its own variable:

```bash
while IFS=, read -r date town state gallons price total; do
  echo "$town"
done < receipts/fuel-2019.csv
```

To skip the header, feed the loop from `tail` instead of the file: `done < <(tail -n +2 FILE)`.
For fields you don't need, use `_` as the name: `read -r _ town _ gallons _ _`.
(`<( … )` is *process substitution*: it looks like a file holding the command's output.)

## Your turn

For every 2019 receipt, print the town and the gallons, like `Kanab: 17.2 gallons`.

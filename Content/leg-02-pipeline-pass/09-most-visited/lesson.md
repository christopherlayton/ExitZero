# The Most Visited Town

The fuel receipts hold the route. One pipeline can find the town where Mags bought fuel most
often, over all nineteen years.

New pieces:

- **`uniq -c`** puts a count in front of each line: how many neighbouring copies there were.
- **`sort -rn`** sorts **n**umerically, in **r**everse (biggest first).
- **`receipts/*.csv`** means every `.csv` file in `receipts`. (The `*` is a *glob*; Quote
  Canyon covers them properly.)
- **`tail -q -n +2 FILES…`** prints each file from line 2, so every header is skipped.
  `-q` stops it printing a `==> name <==` line before each file.

The classic counting pipeline:

```bash
... | sort | uniq -c | sort -rn | head -n 1
```

## Your turn

Print the town with the most fuel stops across every year, with its count, the way
`uniq -c` prints it.

> One of the files was saved on Windows and ends its lines with `\r\n`. The town column
> isn't the last one, so here it doesn't matter. In the Sed & Awk Badlands it will.

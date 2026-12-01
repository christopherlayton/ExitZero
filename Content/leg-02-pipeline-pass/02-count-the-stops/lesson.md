# Count the Stops

Each fuel receipt is one line of `receipts/fuel-2019.csv`, after a header line:

```text
date,town,state,gallons,price,total
15 Jun 2019,Kanab,UT,17.2,3.25,55.90
```

`wc -l FILE` counts lines, but that would count the header too. **`tail -n +2`** prints a
file from line 2 onwards, so pipe that into `wc -l`:

```bash
tail -n +2 FILE | wc -l
```

When `wc` reads from a pipe it has no file name to print, so it prints only the number.

## Your turn

How many times did Mags buy fuel in 2019? Print the number.

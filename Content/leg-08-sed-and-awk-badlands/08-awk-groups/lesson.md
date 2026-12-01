# awk Groups

An awk **array** can be indexed by text, which makes totals per group easy:

```bash
awk -F, 'NR > 1 { g[$3] += $4 } END { for (s in g) print s, g[s] }' file
```

`for (s in g)` visits the keys in no particular order, so sort the output afterwards.

## Your turn

For 2019, print the gallons bought in each state, one state per line, sorted by state,
with one decimal: `NM 42.5`.

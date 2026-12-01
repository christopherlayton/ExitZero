# Yes or No

A function's exit status is the status of its last command, so a function can answer a
yes/no question and be used straight in an `if`:

```bash
is_trip() { [ -f "$1/notes.txt" ]; }
if is_trip "2019/2019 - Moab"; then echo yes; fi
```

## Your turn

Write `visited TOWN YEAR`, which succeeds if Mags bought fuel in TOWN that YEAR (from
`receipts/fuel-YEAR.csv`) and fails if not, printing nothing either way. Then print
`Kanab 2019: yes` and `Moab 2019: no` using it (the second because she didn't buy fuel
in Moab that year).

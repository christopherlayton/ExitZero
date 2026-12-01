# awk Sums

awk does decimals (Bash doesn't), and it remembers variables from line to line:

```bash
awk -F, 'NR > 1 { sum += $6 } END { printf "%.2f\n", sum }' file
```

`END { … }` runs once, after the last line.

## Your turn

Print how much Mags spent on fuel in 2019, to the cent (like `512.34`).

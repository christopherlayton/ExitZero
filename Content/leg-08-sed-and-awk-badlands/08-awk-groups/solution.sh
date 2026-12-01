#!/usr/bin/env bash
# 2019: gallons per state, sorted by state, one decimal (e.g. NM 42.5)
awk -F, 'NR > 1 { g[$3] += $4 } END { for (s in g) printf "%s %.1f\n", s, g[s] }' receipts/fuel-2019.csv | sort

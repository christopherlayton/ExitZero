#!/usr/bin/env bash
# Print the total spent on fuel in 2019, to two decimals.
awk -F, 'NR > 1 { sum += $6 } END { printf "%.2f\n", sum }' receipts/fuel-2019.csv

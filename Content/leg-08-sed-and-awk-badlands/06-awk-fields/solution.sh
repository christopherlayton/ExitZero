#!/usr/bin/env bash
# For every 2019 receipt (no header), print: TOWN: $TOTAL
awk -F, 'NR > 1 { print $2 ": $" $6 }' receipts/fuel-2019.csv

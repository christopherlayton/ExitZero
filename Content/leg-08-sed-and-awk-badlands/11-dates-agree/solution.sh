#!/usr/bin/env bash
# For each year: YEAR AVERAGE_PRICE_PER_GALLON (two decimals), sorted by year, all receipts.
tail -q -n +2 receipts/*.csv | awk -F, '
  match($1, /[0-9][0-9][0-9][0-9]/) { y = substr($1, RSTART, 4); sum[y] += $5; n[y]++ }
  END { for (y in sum) printf "%s %.2f\n", y, sum[y] / n[y] }
' | sort

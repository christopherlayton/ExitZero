expect_exit 0
want=$(cd "$EXITZERO_WORK" && awk -F, 'NR > 1 { g[$3] += $4 } END { for (s in g) printf "%s %.1f\n", s, g[s] }' receipts/fuel-2019.csv | sort)
expect_stdout "$want" --label "Prints gallons per state"

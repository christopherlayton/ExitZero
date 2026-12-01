expect_exit 0
want=$(cd "$EXITZERO_WORK" && awk -F, 'NR > 1 { s += $6 } END { printf "%.2f\n", s }' receipts/fuel-2019.csv)
expect_stdout "$want" --label "Prints the 2019 total"

expect_exit 0
want=$(cd "$EXITZERO_WORK" && tail -n +2 receipts/fuel-2019.csv | sort -t, -k5,5 -n | head -n 3 | column -t -s,)
expect_stdout "$want" --label "Prints the three cheapest, lined up"
expect_used column

expect_exit 0
want=$(cd "$EXITZERO_WORK" && tail -n +2 receipts/fuel-2019.csv | cut -d, -f2,6 | sed 's/,/: $/')
expect_stdout "$want" --label "Prints each town and its total"
expect_used awk

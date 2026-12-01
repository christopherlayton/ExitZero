expect_exit 0
want=$(cd "$EXITZERO_WORK" && tail -n +2 receipts/fuel-2019.csv | cut -d, -f2,4 | sed 's/,/: /; s/$/ gallons/')
expect_stdout "$want" --label "Prints each town and its gallons"
expect_used read -r

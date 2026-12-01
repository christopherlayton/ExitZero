expect_exit 0
want=$(cd "$EXITZERO_WORK" && grep -hE ',(UT|AZ),' receipts/*.csv | wc -l | tr -d ' ')
expect_stdout "$want" --label "Prints the number of Utah and Arizona stops"

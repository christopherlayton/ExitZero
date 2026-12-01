expect_exit 0
want=$(cd "$EXITZERO_WORK" && grep -hE '^[0-9]{2}/[0-9]{2}/[0-9]{4},' receipts/*.csv | wc -l | tr -d ' ')
expect_stdout "$want" --label "Counts the US-style dates"

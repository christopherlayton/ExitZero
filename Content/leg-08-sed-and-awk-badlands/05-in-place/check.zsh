expect_exit 0
expect_file utah.csv --content "$(sed 's/,UT,/,Utah,/g' "$EXITZERO_WORK/receipts/fuel-2019.csv")" --label "utah.csv says Utah"
expect_unchanged receipts/fuel-2019.csv --label "The receipts themselves are unchanged"
expect_used -i

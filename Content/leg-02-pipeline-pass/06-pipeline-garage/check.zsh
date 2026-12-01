expect_exit 0
want=$(cd "$EXITZERO_WORK" && tail -n +2 receipts/fuel-2019.csv | cut -d, -f2 | sort | uniq -c | sort -rn)
expect_stdout "$want" --label "Prints each 2019 town with its count, most visited first" \
  --message "Skip the header, cut out the town, sort, count with uniq -c, then sort the counts with sort -rn."
expect_used uniq -c

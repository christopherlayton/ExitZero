expect_exit 0
want=$(cd "$EXITZERO_WORK" && tail -q -n +2 receipts/*.csv | cut -d, -f2 | sort | uniq -c | sort -rn | head -n 1)
town=${want##* [0-9]## }
expect_stdout --regex "^ *[0-9]+ ${town}$" --label "Names the most visited town" \
  --message "Count the towns over all the years with sort | uniq -c, then sort the counts biggest first."
expect_stdout "$want" --label "Prints its count the way uniq -c does"
expect_used uniq -c

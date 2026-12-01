expect_exit 0
want=$(cd "$EXITZERO_WORK" && tail -n +2 receipts/fuel-2019.csv | cut -d, -f2 | sort | uniq -c | sort -rn | head -n 1)
expect_stdout "$want" --label "Prints 2019's most visited town and its count" \
  --message "The most visited town has the biggest count: sort the counts with sort -rn, and leave out the header."
expect_stdout --regex '^ *[0-9]+ [A-Z]' --label "Prints a count and a town"

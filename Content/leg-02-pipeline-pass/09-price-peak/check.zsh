expect_exit 0
expect_used sort
want=$(tail -n +2 "$EXITZERO_WORK/gasoline-weekly.csv" | sort -t, -k2 -n | tail -n 1)
expect_stdout "$want" --label "Prints the week with the highest price" \
  --message "Sort the lines (without the header) by the price, as numbers, and print the last one."

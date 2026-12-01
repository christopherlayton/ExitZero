expect_exit 0
expect_stdout "$(cd "$EXITZERO_WORK" && tail -n +2 receipts/fuel-2019.csv | head -n 3; tail -n 1 receipts/fuel-2019.csv)" --label "Prints the first three receipts, then the last" \
  --message "First the three receipts after the header, then the last line of the file."
expect_used head

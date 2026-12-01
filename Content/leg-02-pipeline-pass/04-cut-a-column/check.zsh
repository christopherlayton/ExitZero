expect_exit 0
expect_stdout "$(cd "$EXITZERO_WORK" && tail -n +2 receipts/fuel-2019.csv | cut -d, -f2)" --label "Prints each 2019 town, in order" \
  --message "One town per line, in the order of the receipts, without the header."
expect_used cut

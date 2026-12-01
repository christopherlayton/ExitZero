expect_exit 0
expect_stdout "$(cd "$EXITZERO_WORK" && tail -n +2 receipts/fuel-2019.csv | cut -d, -f2 | sort -u)" --label "Prints each 2019 town once, sorted" \
  --message "Each town once, alphabetical, no header."

expect_exit 0
expect_file fuel-2016-unix.csv --content "$(tr -d '\r' < "$EXITZERO_WORK/receipts/fuel-2016.csv")" --label "fuel-2016-unix.csv has no carriage returns"
expect_unchanged receipts/fuel-2016.csv --label "The original is left alone"

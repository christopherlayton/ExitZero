expect_exit 0
expect_var trip "Black Hills"
expect_var year 2019
expect_stdout "In 2019 Mags went to Black Hills."
check_that --label "Uses the variables in the sentence" \
  --message "Build the sentence from \$year and \$trip rather than typing the words in." \
  grep -Eq '\$\{?trip.*|\$\{?year' "$EXITZERO_SYS/script.sh"

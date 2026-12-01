expect_exit 0
expect_stdout "$(cd "$EXITZERO_WORK" && tail -q -n +2 receipts/*.csv | cut -d, -f2 | sort -u | wc -l | tr -d ' ')"
expect_used mktemp -d
expect_used trap
check_that --label "The scratch folder is gone afterwards" test -z "$(ls -A "$EXITZERO_RUN/home/tmp")"

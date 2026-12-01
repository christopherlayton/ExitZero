expect_exit 0
expect_stdout "2010 34"$'\n'"2014 34"$'\n'"2023 34" --label "Three years tie: 2010, 2014 and 2023, with 34 each"
check_that --label "Counts in parallel (& or xargs -P)" grep -Eq '(^|[^&>])&([^&>]|$)|xargs .*-P' "$EXITZERO_SYS/script.sh"

expect_exit 0
n9=$(cd "$EXITZERO_WORK" && find 2009 -path '*/photos/*' -type f | wc -l | tr -d ' ')
n10=$(cd "$EXITZERO_WORK" && find 2010 -path '*/photos/*' -type f | wc -l | tr -d ' ')
expect_stdout "2009: $n9"$'\n'"2010: $n10" --label "Prints both counts"
expect_used wait --label "Waits for the background jobs"
check_that --label "Starts something in the background with &" grep -Eq '(^|[^&>])&([^&>]|$)' "$EXITZERO_SYS/script.sh"

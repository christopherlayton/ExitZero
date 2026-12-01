expect_exit 0
expect_stdout "no README" --label "With no README: no README"
check_that --label "Uses && and || on one line" grep -Eq '&&.*\|\|' "$EXITZERO_SYS/script.sh"

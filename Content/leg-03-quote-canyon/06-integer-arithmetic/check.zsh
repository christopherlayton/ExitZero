expect_exit 0
expect_stdout $'Total: 1234 miles in 9 days\nAbout 137 miles a day'
check_that --label "Works it out with \$(( ))" --message "Use \$(( miles / days )) so it works for other numbers." \
  grep -q '\$((' "$EXITZERO_SYS/script.sh"

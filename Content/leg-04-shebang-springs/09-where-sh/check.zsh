expect_exit 0
expect_stdout "This trip is: 2011 - Death Valley" --label "Prints the trip's name on one line"
check_that --label "Starts with a shebang" head -c 2 "$EXITZERO_SYS/script.sh" | grep -q '#!'

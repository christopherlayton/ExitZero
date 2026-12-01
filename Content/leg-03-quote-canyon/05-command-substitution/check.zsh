expect_exit 0
n=$(ls "$EXITZERO_WORK/2019" | wc -l | tr -d ' ')
expect_stdout "Mags took $n trips in 2019." --label "Prints the number of 2019 trips"
check_that --label "Counts with command substitution" --message "Count the folders with \$( … ) rather than typing the number." \
  grep -q '\$(' "$EXITZERO_SYS/script.sh"

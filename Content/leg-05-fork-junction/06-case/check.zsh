expect_exit 0
expect_stdout 8 --label "4/5 is 8"
expect_used case
run_script --args 7/10
expect_stdout 7 --label "7/10 is 7"
run_script --args '***'
expect_stdout 6 --label "*** is 6"
run_script --args '*****'
expect_stdout 10 --label "***** is 10"
run_script --args great
expect_stdout "unknown rating" --label "Anything else is an unknown rating"
expect_exit 1 --label "…and exits 1"

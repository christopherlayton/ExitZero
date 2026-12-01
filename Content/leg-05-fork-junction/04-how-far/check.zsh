expect_exit 0
expect_stdout "long haul"
run_script --args 1000
expect_stdout "road trip" --label "1000 is a road trip (not over 1000)"
run_script --args 301
expect_stdout "road trip" --label "301 is a road trip"
run_script --args 300
expect_stdout "day trip" --label "300 is a day trip"

expect_exit 0
expect_stdout --line "Trip: Black Hills" --label "Prints the Black Hills notes"
expect_stderr_empty
run_script --args "2014/2014 - Big Sur"
expect_stdout --line "Trip: Big Sur" --label "Also works for 2014 - Big Sur"

expect_exit 0
expect_stdout "Staying." --label "No argument: Staying."
expect_stderr_empty --label "No error message"
run_script --args yes
expect_stdout "Going!" --label "yes: Going!"
run_script --args "not today"
expect_stdout "Staying." --label "Two words: Staying., without an error"
expect_stderr_empty --label "…and no error"

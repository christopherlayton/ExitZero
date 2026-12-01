expect_exit 0
expect_stdout "143" --label "Prints 143 (128 + 15, for TERM)"
expect_used kill --label "Uses kill"
expect_used wait --label "Uses wait"

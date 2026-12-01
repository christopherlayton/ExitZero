expect_exit 0
expect_stdout "Driving"$'\n'"Packing up" --label "Prints Driving, then Packing up, and nothing after"
expect_used trap --label "Uses trap"
expect_used kill --label "Sends the signal with kill"

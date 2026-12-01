expect_stdout --line "fuel-2019.csv" --label "The listing still prints"
expect_stderr_empty --label "No error reaches the screen"
expect_file errors.txt --contains "nowhere" --label "errors.txt holds the error about nowhere"

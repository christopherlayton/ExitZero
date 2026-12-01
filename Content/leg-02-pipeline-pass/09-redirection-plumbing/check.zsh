expect_stdout "" --label "Nothing on the screen"
expect_stderr_empty --label "No errors on the screen"
expect_file all.txt --contains "nowhere" --label "all.txt holds the error"
expect_file all.txt --contains "fuel-2019.csv" --label "all.txt holds the listing"

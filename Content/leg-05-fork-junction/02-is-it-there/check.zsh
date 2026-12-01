expect_exit 0
expect_stdout "found README.txt"
run_script --args "nope.txt"
expect_stdout "no nope.txt" --label "Says no for a missing file"
run_script --args "favourites/best of 2019 [final].txt"
expect_stdout "found favourites/best of 2019 [final].txt" --label "Copes with spaces in the name"
run_script --args "2019"
expect_stdout "no 2019" --label "A folder isn't a file"

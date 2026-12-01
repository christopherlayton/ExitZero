expect_exit 0
expect_pwd 2019 --message "At the end, the script should be in the 2019 folder. Use cd 2019."
expect_stdout --regex '/2019$' --label "Prints the path of the 2019 folder" \
  --message "Print where you are with pwd after the cd. Its line should end in /2019."
expect_stdout --line "2019 - Black Hills" --label "Lists the 2019 trips" \
  --message "List the folder with ls after the cd: it should show the 2019 trip folders."
expect_used pwd

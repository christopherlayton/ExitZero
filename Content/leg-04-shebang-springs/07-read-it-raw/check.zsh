expect_exit 0
expect_stdout 'Got: Pump\2 at Kanab' --label "Prints the line exactly, backslash included" \
  --message "Read with read -r so the backslash is kept."
run_script --stdin $'C:\\vans\\shebang\n'
expect_stdout 'Got: C:\vans\shebang' --label "Keeps backslashes in other lines too"

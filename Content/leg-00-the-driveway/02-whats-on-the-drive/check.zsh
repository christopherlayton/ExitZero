expect_exit 0
expect_used ls --message "Use the ls command to list the folder."
expect_stdout --line "2005" --label "Lists the year folders" \
  --message "The listing should include the year folders, like 2005."
expect_stdout --line "README.txt" --label "Lists README.txt"
expect_stdout "$(cd "$EXITZERO_WORK" && /bin/ls)" --label "Prints exactly what ls prints"

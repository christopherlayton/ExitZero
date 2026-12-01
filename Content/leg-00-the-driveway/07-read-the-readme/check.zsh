expect_exit 0
expect_stdout "$(cat "$EXITZERO_WORK/README.txt")" --label "Prints README.txt" \
  --message "Print the whole of README.txt with cat."

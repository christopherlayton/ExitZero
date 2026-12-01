expect_exit 0
expect_used wc
size=$(wc -c < "$EXITZERO_WORK/README.txt" | tr -d ' ')
expect_stdout --regex "^ *$size README.txt$" --label "Prints the byte count of README.txt" \
  --message "Print just the byte count and the name, like wc -c prints them."

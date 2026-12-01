expect_exit 0
expect_stdout "$(cat "$EXITZERO_WORK/.campsites.txt")" --label "Prints the hidden file" \
  --message "List everything with ls -a to find the hidden file, then print it with cat."

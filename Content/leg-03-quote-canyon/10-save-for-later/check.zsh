expect_exit 0
expect_stdout "$(cat "$EXITZERO_WORK/favourites/\$ave for later/canyon.txt")" --label "Prints canyon.txt" \
  --message "Quote the path so the \$ stays a plain character: single quotes do that."
expect_stderr_empty

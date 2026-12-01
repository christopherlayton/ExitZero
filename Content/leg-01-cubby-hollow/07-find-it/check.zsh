expect_exit 0
expect_used find
count=0
while IFS= read -r line; do
  expect_stdout --line "$line" --label "Finds $line"
  (( count++ ))
done < <(cd "$EXITZERO_WORK" && find 2019 -name notes.txt)
want=$(cd "$EXITZERO_WORK" && find 2019 -name notes.txt | sort)
check_that --label "Prints only those paths" --message "Print the notes.txt paths and nothing else." \
  test "$(sort < "$__ez_ctx_out")" = "$want"

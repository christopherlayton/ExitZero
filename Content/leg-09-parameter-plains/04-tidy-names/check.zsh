expect_exit 0
want=$(cd "$EXITZERO_WORK/drafts" && for f in *; do print -r -- "${(L)f// /-}"; done)
expect_stdout "$want" --label "Prints each name in lower case with dashes for spaces"
expect_not_used tr --label "No tr" --message "Do it with parameter expansion: \${name,,} and \${name// /-}."

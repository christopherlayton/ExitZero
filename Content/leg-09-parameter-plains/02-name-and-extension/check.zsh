expect_exit 0
want=$(cd "$EXITZERO_WORK/drafts" && for f in *; do print -r -- "${f%.*}"; done)
expect_stdout "$want" --label "Prints each name without its folder and extension"
expect_stdout --line "packing.list" --label "packing.list.txt loses only .txt"
expect_stdout --line "README" --label "README, with no extension, is unchanged"
expect_not_used basename --label "No basename" --message "Use \${f##*/} instead of basename here."
expect_not_used sed --label "No sed"

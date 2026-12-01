expect_exit 0
want=$(cd "$EXITZERO_WORK" && ls -d 20*/*/ | sed 's:/$::' | sort -r)
expect_stdout "$want" --label "Every trip folder, newest first"
expect_not_used ls --label "No ls"
expect_not_used sort --label "No sort"

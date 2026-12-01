expect_exit 0
want=$(cd "$EXITZERO_WORK" && for f in "2019/2019 - White Sands/photos/"*; do basename "$f"; done)
expect_stdout "$want" --label "Prints each photo name whole"
expect_not_used ls --message "Loop over a glob, not over the output of ls."

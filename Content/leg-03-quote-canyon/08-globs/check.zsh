expect_exit 0
want=$(cd "$EXITZERO_WORK" && printf '%s\n' "2019/2019 - White Sands/photos/"*)
expect_stdout "$want" --label "Prints every White Sands photo path"
expect_not_used ls --message "Use a glob with printf rather than ls."

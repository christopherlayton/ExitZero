expect_exit 0
got=$(cd "$EXITZERO_WORK" && ZDOTDIR=$HOME zsh -i -c 'print -rnP -- "$PROMPT"' 2>&1)
check_that --label "The prompt is: work % " test "$got" = "work % " \
  --message "A new zsh's prompt was: $got"

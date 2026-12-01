expect_exit 0
want=$(cd "$EXITZERO_WORK" && ls -d 20*/*/)
got=$(cd "$EXITZERO_WORK" && ZDOTDIR=$HOME zsh -i -c trips 2>&1)
check_that --label "A new interactive zsh knows trips" test "$got" = "$want" \
  --message "A new zsh didn't get trips right. Look in ~/.zshrc: is the line alias trips='ls -d 20*/*/' there, quotes and all?"
check_that --label "The glob is kept in the alias, not expanded" grep -Fq "20*/*/" "$HOME/.zshrc" \
  --message "The alias in ~/.zshrc should contain 20*/*/ itself."

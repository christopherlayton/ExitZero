expect_exit 0
expect_stdout --line "$(cd "$EXITZERO_WORK" && du -sh 2019)" --label "Prints the size of 2019 with du -sh"
expect_stdout --line "$(cd "$EXITZERO_WORK" && file README.txt)" --label "Prints what file says about README.txt"

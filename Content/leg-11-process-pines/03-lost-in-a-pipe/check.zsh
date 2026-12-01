expect_exit 0
n=$(grep -cv '^#' "$EXITZERO_WORK/campsites.txt")
expect_stdout "$n campsites" --label "Prints the real number of campsites"
expect_used while --label "Keeps the while loop"
expect_used read --label "Keeps read"

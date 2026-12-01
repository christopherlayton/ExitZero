expect_exit 0
want=$(cd "$EXITZERO_WORK" && for y in 20*/; do echo "$(basename "$y"): $(( $(ls "$y" | wc -l) )) trips"; done)
expect_stdout "$want" --label "Prints every year with its number of trips"

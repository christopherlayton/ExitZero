expect_exit 0
want=$(cd "$EXITZERO_WORK" && for y in 20*/; do if (( $(ls "$y" | wc -l) == 3 )); then echo "First year with 3 trips: $(basename "$y")"; break; fi; done)
expect_stdout "$want" --label "Finds the first year with three trips"
expect_used break

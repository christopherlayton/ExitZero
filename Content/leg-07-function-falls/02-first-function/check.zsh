expect_exit 0
want=$(grep '^Nights:' "$EXITZERO_WORK/2019/2019 - Black Hills/notes.txt" | cut -d' ' -f2)
expect_stdout "$want" --label "Prints the Black Hills nights"
expect_function nights
other=$(grep '^Nights:' "$EXITZERO_WORK/2014/2014 - Big Sur/notes.txt" | cut -d' ' -f2)
call_function nights "2014/2014 - Big Sur" --stdout "$want"$'\n'"$other" --label "nights works for Big Sur too"

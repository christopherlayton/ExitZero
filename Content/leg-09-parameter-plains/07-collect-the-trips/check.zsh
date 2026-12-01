expect_exit 0
t=( $EXITZERO_WORK/20*/*(/) )
t=( ${t#$EXITZERO_WORK/} )
expect_stdout "$#t trips"$'\n'"First: $t[1]"$'\n'"Last: $t[-1]" --label "Prints the count, the first trip and the last"

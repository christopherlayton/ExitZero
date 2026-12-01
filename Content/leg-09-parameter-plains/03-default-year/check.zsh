trips() { print "Trips in $1:"; for t in $EXITZERO_WORK/$1/*(/); do print -r -- ${t:t}; done }
expect_exit 0
expect_stdout "$(trips 2024)" --label "With no argument: the 2024 trips"
run_script --args 2009 --
expect_stdout "$(trips 2009)" --label "With 2009: the 2009 trips"
run_script --args "" --
expect_stdout "$(trips 2024)" --label "With an empty argument: 2024 too" --message "Use :- (with the colon) so an empty argument also gets the default."

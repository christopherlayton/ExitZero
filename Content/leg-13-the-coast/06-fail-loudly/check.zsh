n=$(print -l $EXITZERO_WORK/2019/*(/) | wc -l | tr -d ' ')
expect_exit 0
expect_stdout "$n" --label "2019: the number of trips"
run_script --args 2020 --
expect_exit 1 --label "2020: exit status 1"
expect_stderr "trips: no trips in 2020" --label "…and trips: no trips in 2020 on stderr"
expect_function die --label "Has a die function"

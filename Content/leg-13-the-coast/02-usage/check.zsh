trips() { for t in $EXITZERO_WORK/$1/*(/); do print -r -- ${t:t}; done }
expect_exit 0
expect_stdout "$(trips 2019)" --label "With 2019: the 2019 trips"
run_script --args --
expect_exit 2 --label "With no argument: exit status 2"
expect_stderr "Usage: trips YEAR" --label "…and the usage line on stderr"
expect_stdout "" --label "…and nothing on stdout"
run_script --args -h --
expect_exit 0 --label "With -h: exit status 0"
expect_stdout "Usage: trips YEAR" --label "…and the usage line on stdout"

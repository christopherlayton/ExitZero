n=$(print -l $EXITZERO_WORK/2019/*(/) | wc -l | tr -d ' ')
expect_exit 0
expect_stdout "$n" --label "Prints the number of 2019 trips, alone on stdout"
expect_stderr "[info] counting trips in 2019" --label "With -v: the log line on stderr"
run_script --args 2009 --
n9=$(print -l $EXITZERO_WORK/2009/*(/) | wc -l | tr -d ' ')
expect_stdout "$n9" --label "Without -v: the 2009 count"
expect_stderr_empty --label "Without -v: nothing on stderr"

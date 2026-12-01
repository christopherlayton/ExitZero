expect_exit 0
expect_stdout "dry_run=1 verbose=0 out=report.txt"$'\n'"args: a b" --label "-n -o report.txt a b"
run_script --args -vo log.txt "one arg" --
expect_stdout "dry_run=0 verbose=1 out=log.txt"$'\n'"args: one arg" --label "-vo log.txt, joined"
run_script --args -x --
expect_exit 2 --label "An unknown option: exit status 2"
expect_stderr --contains "Usage:" --label "…with the usage line on stderr"
expect_used getopts --label "Uses getopts"

expect_exit 0
expect_stdout "Total: 300"
call_function total 1234 4321 --stdout $'Total: 300\n5555' --label "total prints big sums (after the script's own line)"

expect_exit 0
expect_stdout $'[Big Sur]\n[Death Valley]\n[Moab]'
run_script --args "a  b" "" c
expect_stdout $'[a  b]\n[]\n[c]' --label "Keeps spaces and empty arguments"

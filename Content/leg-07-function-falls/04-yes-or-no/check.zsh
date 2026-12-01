expect_exit 0
expect_stdout $'Kanab 2019: yes\nMoab 2019: no'
expect_function visited
call_function visited Kanab 2005 --status 0 --label "visited Kanab 2005 succeeds"
call_function visited Nowhere 2005 --status 1 --label "visited Nowhere 2005 fails"

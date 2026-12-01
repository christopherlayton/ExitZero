expect_exit 0
expect_stdout "ok 14 nights"$'\n'"ok 20 nights"$'\n'"ok 6 nights"$'\n'"3 passed, 0 failed" --label "Three tests pass"
expect_function assert_eq --label "Has an assert_eq function"

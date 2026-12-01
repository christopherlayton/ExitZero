expect_exit 0
expect_stdout "39" --label "pbpaste prints 39"
expect_mock_called pbcopy --label "Uses pbcopy"
expect_mock_called pbpaste --label "Uses pbpaste"

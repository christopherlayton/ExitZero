expect_exit 0
expect_stdout "Shebang" --label "Reads back Shebang"
expect_mock_called defaults write app.exitzero.van name --label "Writes the name"

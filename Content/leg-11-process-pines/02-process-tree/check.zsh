expect_exit 0
expect_stdout "Utah" --label "The child bash prints Utah"
expect_used export --label "Uses export"
expect_used bash -c --label "Starts a child bash"

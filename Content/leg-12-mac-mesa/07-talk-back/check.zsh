expect_exit 0
expect_mock_called say "We made it" --label "Says We made it"
expect_mock_called osascript -e 'display notification "We made it" with title "Shebang"' --label "Shows the notification"

expect_exit 0
agent=$HOME/Library/LaunchAgents/app.exitzero.backup.plist
check_that --label "The plist exists and is valid" plutil -lint -s "$agent"
check_that --label "Label is app.exitzero.backup" test "$(plutil -extract Label raw "$agent" 2>&1)" = app.exitzero.backup
check_that --label "It runs /usr/local/bin/backup.sh" test "$(plutil -extract ProgramArguments.0 raw "$agent" 2>&1)" = /usr/local/bin/backup.sh
check_that --label "At 6:45" test "$(plutil -extract StartCalendarInterval.Hour raw "$agent" 2>&1):$(plutil -extract StartCalendarInterval.Minute raw "$agent" 2>&1)" = 6:45
expect_mock_called launchctl bootstrap --label "Loads it with launchctl bootstrap"

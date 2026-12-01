expect_exit 0
expect_stdout --regex '^45[[:space:]]+6[[:space:]]+\*[[:space:]]+\*[[:space:]]+1-5[[:space:]]+/usr/local/bin/backup\.sh$' --label "The crontab runs backup.sh at 6:45 on weekdays"
expect_mock_called crontab - --label "Installs it with crontab -"

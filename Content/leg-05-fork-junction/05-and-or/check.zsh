expect_exit 0
expect_stdout $'backed up\nno such folder'
expect_file backup/README.txt
expect_stderr_empty
expect_used "&&" --message "Chain the backup steps with &&."
expect_used "||" --message "Use || to react when cd fails."

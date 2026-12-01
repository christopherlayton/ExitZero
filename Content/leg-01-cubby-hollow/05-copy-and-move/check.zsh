expect_exit 0
expect_file backup/README.txt --content "$(cat "$EXITZERO_WORK/README.txt")" --label "backup/README.txt is a copy of README.txt"
expect_unchanged README.txt --label "README.txt is still there (copied, not moved)"
expect_file tools/where.sh --label "where.sh is in tools"
expect_no_file scripts/where.sh --label "where.sh has left scripts (moved, not copied)"

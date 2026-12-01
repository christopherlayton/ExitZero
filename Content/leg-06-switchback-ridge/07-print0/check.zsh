expect_exit 0
expect_no_file "old notes.tmp"
expect_no_file "2019/2019 - Black Hills/route draft.tmp"
expect_no_file "2021/scratch.tmp"
expect_unchanged "2021/scratch.txt" --label "Other files are kept"
expect_used -print0

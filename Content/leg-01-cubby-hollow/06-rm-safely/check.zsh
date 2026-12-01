expect_exit 0
expect_no_file junk/old-1.tmp
expect_no_file junk/old-2.tmp
expect_no_file junk/old-3.tmp
expect_no_file junk/empty --label "junk/empty is gone"
expect_unchanged junk/keep-me.txt --label "keep-me.txt is kept"
expect_unchanged notes.txt --label "Nothing else is touched"
expect_not_used -rf --message "This level doesn't need rm -rf. Delete the files by name."

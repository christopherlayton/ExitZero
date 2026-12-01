expect_exit 0
expect_dir old-notes --label "There's a folder called old-notes"
expect_file old-notes/README.txt --label "README.txt is inside old-notes"
expect_no_file README.txt --label "README.txt has left the top of the drive"
expect_no_file archive --label "There's no folder called archive any more (it was renamed)"

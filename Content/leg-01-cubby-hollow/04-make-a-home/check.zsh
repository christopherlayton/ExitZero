expect_exit 0
expect_dir sorted
expect_dir sorted/2019
expect_dir sorted/2019/photos
expect_file sorted/README.txt --content "" --label "sorted/README.txt is an empty file"
expect_unchanged README.txt --label "The drive's own README.txt is left alone"

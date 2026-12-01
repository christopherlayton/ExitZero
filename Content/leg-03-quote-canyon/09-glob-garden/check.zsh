expect_exit 0
expect_stdout $'photos/DSC00012.JPG\nphotos/IMG_0042.JPG\nphotos/img_42.jpeg\nphotos/photo 3.jpg' \
  --label "Prints the four photos, sorted" --message "Match .jpg, .JPG and .jpeg with character classes, and leave out notes.txt and the hidden file."
expect_not_used ls --message "Let the glob do the work, with printf, rather than ls."

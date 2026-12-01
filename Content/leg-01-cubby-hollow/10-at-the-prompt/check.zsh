expect_dir favourites
expect_file favourites/black-hills.txt --content "$(cat "$EXITZERO_WORK/2019/2019 - Black Hills/notes.txt")" \
  --label "favourites/black-hills.txt is a copy of the Black Hills notes"
expect_unchanged "2019/2019 - Black Hills/notes.txt" --label "The original notes are still in place"
expect_history 'ls*favourites*' --label "You looked inside favourites with ls" \
  --message "Finish by listing the folder: ls favourites."

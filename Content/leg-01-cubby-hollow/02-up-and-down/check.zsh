expect_exit 0
expect_stdout --line "Trip: Black Hills" --label "Prints the Black Hills notes" \
  --message "Go into the Black Hills folder (quote the path) and cat notes.txt."
expect_pwd . --label "Ends back where it started" \
  --message "Finish with cd ../.. so the script ends at the top of the drive."
expect_used cd ../..

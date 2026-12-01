expect_exit 0
expect_stdout "would remove a.tmp"$'\n'"would remove trip plan.tmp"$'\n'"would remove z.tmp" --label "-n lists the three .tmp files"
expect_file "trip plan.tmp" --label "…and removes nothing"
expect_file a.tmp --label "…a.tmp is still there"
run_script --args --
expect_stdout "removed a.tmp"$'\n'"removed trip plan.tmp"$'\n'"removed z.tmp" --label "Without -n: removes them"
expect_tree "notes.txt
photo 1.jpg" --label "Only the .tmp files are gone"
badge safe-hands

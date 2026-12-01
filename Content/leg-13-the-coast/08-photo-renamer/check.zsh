trip="2011/2011 - Acadia/photos"
typeset -A seen
plan=() olds=() news=()
for p in $EXITZERO_WORK/$trip/*(.); do
  d=$(awk '/^Taken:/ { print $2 }' $p)
  seen[$d]=$(( ${seen[$d]:-0} + 1 ))
  n=$(printf '%s_%03d.jpg' $d $seen[$d])
  plan+=( "${p:t} -> $n" ) olds+=( ${p:t} ) news+=( $n )
done
plan_text=${(F)plan}

step 1
run_script --args --
expect_exit 2 --label "No folder: exit status 2"
expect_stderr "Usage: rename [-n] FOLDER" --label "…and the usage line on stderr"
run_script --args nowhere --
expect_exit 1 --label "A folder that doesn't exist: exit status 1"
expect_stderr --contains "nowhere" --label "…and an error naming it on stderr"

step 2
run_script --args -n $trip --
expect_exit 0 --label "-n: exit status 0"
expect_stdout --contains "$plan_text" --label "-n prints OLD -> NEW for every photo, in order"
expect_file "$trip/$olds[1]" --label "…and renames nothing ($olds[1] is still there)"
expect_file "$trip/$olds[-1]" --label "…nor $olds[-1]"
expect_no_file "$trip/$news[1]" --label "…and makes no $news[1]"

step 3
run_script --args $trip --
expect_exit 0 --label "A real run: exit status 0"
for n in $news; do expect_file "$trip/$n" --label "$n exists"; done
for o in $olds; do expect_no_file "$trip/$o" --label "$o is gone"; done
badge safe-hands

step 4
run_script --args -n $trip --
expect_stdout --line "Would rename $#olds photos" --label "The dry run ends: Would rename $#olds photos"
run_script --args $trip --
expect_stdout --line "Renamed $#olds photos" --label "The real run ends: Renamed $#olds photos"

step 5
expect_shellcheck_clean
expect_stderr_empty --label "A good run prints nothing on stderr"

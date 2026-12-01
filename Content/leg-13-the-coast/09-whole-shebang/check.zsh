route=()
nights=0 miles=0
for notes in $EXITZERO_WORK/20*/*/notes.txt; do
  trip=${notes:h:t}
  n=$(awk -F': ' '/^Nights:/ { print $2 }' $notes)
  m=$(awk -F': ' '/^Miles:/ { print $2 }' $notes)
  route+=( "$trip: $n nights, $m miles" )
  (( nights += n, miles += m ))
done
totals="$#route trips, $nights nights, $miles miles"
full=${(F)route}$'\n'$totals$'\n'"Come back here: Acadia (2011)"

step 1
run_script --args -h --
expect_exit 0 --label "-h: exit status 0"
expect_stdout "Usage: shebang [-n] [-v] [-o FILE]" --label "…and the usage line"
run_script --args -x --
expect_exit 2 --label "An unknown option: exit status 2"
expect_stderr --contains "Usage: shebang" --label "…with the usage line on stderr"

step 2
use_main_run
expect_exit 0 --label "With no options: exit status 0"
expect_stdout --contains "${(F)route}" --label "Every trip, in order, with its nights and miles"

step 3
expect_stdout --line "$totals" --label "The totals: $totals"

step 4
expect_stdout "$full" --label "Ends with Come back here: and the place of her favourite shot"

step 5
run_script --args -n -o itinerary.txt --
expect_stdout "Would write itinerary.txt" --label "-n -o: says what it would write"
expect_no_file itinerary.txt --label "…and writes nothing"
run_script --args -o itinerary.txt --
expect_stdout "" --label "-o: prints nothing"
expect_file itinerary.txt --content "$full" --label "…and writes the whole report to the file"
badge safe-hands

step 6
run_script --args -v --
expect_stderr --regex '^\[info\] ' --label "-v: [info] lines on stderr"
expect_stdout "$full" --label "…and the same report on stdout"
use_main_run
expect_stderr_empty --label "Without -v: nothing on stderr"
expect_shellcheck_clean

expect_exit 0
for d in day1 day2 day3 day4 day5; do expect_dir $d; done
expect_no_file day6 --label "No day6"
expect_used 'day{1..5}' --label "Uses brace expansion" --message "Use mkdir day{1..5}: one command, five folders."

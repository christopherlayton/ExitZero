expect_exit 0
expect_stdout --regex '^10 Muley Point, UT *$' --label "Finds the best campsite, scored 10" \
  --message "Score each rating out of 10 in the case: N/5 doubled, N/10 as it is, two points a star."
expect_used case

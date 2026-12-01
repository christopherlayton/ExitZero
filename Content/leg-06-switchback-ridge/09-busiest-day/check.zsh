expect_exit 0
want=$(cd "$EXITZERO_WORK" && cat 20*/*/photos/* | grep '^Taken:' | sort | uniq -c | sort -rn | head -n 1)
expect_stdout "$want" --label "Finds the busiest day" \
  --message "Collect every Taken: line, then count them with sort | uniq -c and take the biggest."

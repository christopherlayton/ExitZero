expect_exit 0
expect_used "|" --message "Use a pipe: send one command's output into wc -l."
stops=$(tail -n +2 "$EXITZERO_WORK/receipts/fuel-2019.csv" | wc -l | tr -d ' ')
expect_stdout --regex "^ *$stops$" --label "Prints the number of stops" \
  --message "Print just the number of receipt lines, without the header."

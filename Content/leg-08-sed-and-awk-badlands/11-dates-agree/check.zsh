expect_exit 0
want=$(cd "$EXITZERO_WORK" && tail -q -n +2 receipts/*.csv | awk -F, 'match($1, /[0-9][0-9][0-9][0-9]/) { y = substr($1, RSTART, 4); s[y] += $5; c[y]++ } END { for (y in s) printf "%s %.2f\n", y, s[y] / c[y] }' | sort)
expect_stdout "$want" --label "Prints each year's average price a gallon"

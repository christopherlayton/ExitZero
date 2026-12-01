expect_exit 0
want=$(cd "$EXITZERO_WORK/receipts" && { tail -n +2 fuel-2019.csv | cut -d, -f2 | sort -u; tail -n +2 fuel-2021.csv | cut -d, -f2 | sort -u; })
expect_file towns.txt --content "$want" --label "towns.txt holds 2019's towns, then 2021's" \
  --message "Write 2019's list with >, then add 2021's with >> so the first part isn't replaced."
expect_stdout "" --label "Prints nothing (everything went into the file)"
expect_used ">>"

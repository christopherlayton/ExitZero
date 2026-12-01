# Line It Up

- **`sort -t, -kN -n`**: sort by field N of comma-separated lines, as numbers (`-r` to
  reverse). `-k5` alone means "from field 5 to the end of the line"; `-k5,5` is just field 5.
- **`paste a b`**: glue two files together side by side, line by line.
- **`column -t -s,`**: show comma-separated text as neat columns.

## Your turn

Show the three cheapest 2019 fill-ups (by price per gallon, field 5) as neat columns: no
header, cheapest first, through `column -t -s,`.

# Arguments

The words after a script's name arrive as **positional parameters**:

| | Holds |
|---|---|
| `$0` | how the script was called |
| `$1`, `$2`, … | the first, second, … argument |
| `$#` | how many arguments there are |

Run as `./trip.sh Moab 2016`, `$1` is `Moab`, `$2` is `2016` and `$#` is `2`. An argument
with spaces needs quotes when you *call* the script (`./trip.sh "Big Sur" 2014`) and when
you *use* it (`"$1"`).

## Your turn

Print `Trip: Moab, year: 2016 (2 arguments)` from the arguments. The checks also run your
script with other arguments.

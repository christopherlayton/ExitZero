# grep -E

**`grep PATTERN FILES`** prints the lines that match. With **`-E`** the pattern is an
*extended* regular expression, where these work as operators:

| | Means |
|---|---|
| `a|b` | a or b |
| `(…)` | a group |
| `+` `?` `{n}` | one or more, optional, exactly n |
| `^` `$` | start and end of line |
| `[0-9]` | one of a range |

Useful options: `-c` count, `-h` no file names, `-o` only the matched part, `-v` lines that
*don't* match, `-i` ignore case.

## Your turn

How many fuel stops, over all the years, were in Utah or Arizona? Print the number.

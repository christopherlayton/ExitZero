# When the Dates Agree

Nineteen files, three date formats, one with Windows line endings. awk can make them agree:
in every format, the year is the only run of four digits in the date.

awk's `match(text, /regex/)` finds a pattern and sets `RSTART` to where it starts;
`substr(text, start, length)` cuts it out.

## Your turn

For every year, print the year and the average price paid per gallon (field 5), to the
cent, sorted by year: `2005 2.31`. Use the receipts from every year, without headers.

> The price field isn't the last one, so the Windows `\r` (stuck to the last field) doesn't
> get in the way here.

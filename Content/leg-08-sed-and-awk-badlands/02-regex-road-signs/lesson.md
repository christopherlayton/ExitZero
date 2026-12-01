# Regex Road Signs

The receipts use three date formats: `07/04/2019` (to 2010), `2019-07-04` (2011–2017) and
`4 Jul 2019` (from 2018). Each needs its own pattern.

Regular expressions come in flavours:

- **Basic** (plain `grep`, `sed`): `+ ? | { }` are ordinary characters unless written
  `\+ \? \| \{ \}`.
- **Extended** (`grep -E`, `sed -E`, `awk`): they're operators as they are.
- **zsh patterns** aren't regexes at all: they're globs, matching the whole string.

## Then

Count the receipts (all years, no headers) whose date is written the US way, `MM/DD/YYYY`.
Print the number.

# Redirection Plumbing

Every command starts with stdout (1) and stderr (2) pointing at the screen. Each
redirection re-points one of them, **left to right**:

- `> file` re-points 1 at the file; `2> file` re-points 2.
- `2>&1` makes 2 point wherever 1 points *right now*.
- A pipe `|` is connected first, before any of the command's redirections.

That's why `> all.txt 2>&1` puts both in the file, but `2>&1 > all.txt` doesn't: when
`2>&1` runs, stdout is still the screen.

Plumb it in the Garage, then do it in a real script.

## Then

List `receipts` and a missing folder called `nowhere` with one `ls`, sending both the
listing and the error into `all.txt`. Nothing should reach the screen.

> Bash also has `&> file` for both streams at once. It's a Bash (and zsh) extra; plain `sh`
> doesn't have it, so `> file 2>&1` is the portable spelling.

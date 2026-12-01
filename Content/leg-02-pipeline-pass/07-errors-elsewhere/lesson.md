# Errors Elsewhere

`>` is short for `1>`: it redirects stream 1, stdout. To redirect **stderr**, put its number
in front:

```bash
ls receipts nowhere 2> errors.txt   # listing on screen, complaints in errors.txt
ls nowhere 2> /dev/null             # throw errors away
ls receipts nowhere > all.txt 2>&1  # both into one file
```

**`/dev/null`** is a bottomless bin: anything written there disappears.

`2>&1` means "send stderr wherever stdout is going *right now*", so order matters:
`> all.txt 2>&1` puts both in the file, but `2>&1 > all.txt` sends errors to the screen.

## Your turn

List both `receipts` and a folder called `nowhere` (which doesn't exist) in one `ls`
command. The listing should still print, but the error must go into `errors.txt`.

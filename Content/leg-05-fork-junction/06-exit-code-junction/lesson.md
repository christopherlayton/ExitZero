# Exit Code Junction

Every command leaves an exit status, and `&&`, `||` and `;` are junctions that use it:

- `a && b`: on to `b` only if `a` succeeded (status 0).
- `a || b`: on to `b` only if `a` failed.
- `a ; b`: on to `b` either way.
- `! a` flips `a`'s status.

With **`set -e`**, a failed command stops the script, except when the failure is being
tested: before `&&` or `||`, after `!`, or after `if`. Drive statuses through the junction
until it makes sense.

## Then

In one line, print `README is here` if `README.txt` is a file, and `no README` if not. (This
level's folder is empty, so the right answer here is `no README`; the same line works anywhere.)

# Permissions Panel

`ls -l` starts each line with ten characters like `-rwxr-xr-x`:

| Part | Means |
|---|---|
| `-` or `d` | a file or a folder |
| `rwx` | what the **owner** (user) may do: read, write, run |
| `r-x` | what the **group** may do |
| `r-x` | what **others** may do |

In octal each group is one digit: r = 4, w = 2, x = 1, added up. So `rwxr-xr-x` is 755 and
`rw-------` is 600. `chmod 755 file` sets all of them; `chmod u+x file` just adds x for the
owner.

## Then

Two files have been made for you. Make `run.sh` 755 and `secrets.txt` 600.

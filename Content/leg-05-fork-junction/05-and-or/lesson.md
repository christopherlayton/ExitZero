# And, Or

Between commands:

- **`a && b`**: run `b` only if `a` succeeded.
- **`a || b`**: run `b` only if `a` failed.

```bash
cd trips && ls          # list only if the cd worked
cd trips || exit 1      # give up if it didn't
```

## Your turn

1. In one line: make a `backup` folder, then copy `README.txt` into it, then print
   `backed up`, each step only if the one before worked.
2. On the next line: try to `cd` into `nowhere` (hiding its error) and print
   `no such folder` if that fails.

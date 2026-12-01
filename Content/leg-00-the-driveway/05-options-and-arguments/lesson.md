# Options and Arguments

Most commands take two kinds of extra words:

- **Arguments** say *what* to work on: `ls 2019` lists the 2019 folder instead of this one.
- **Options** (or *flags*) change *how* the command works. They start with `-`: `ls -l`
  lists in the long format, with sizes and dates.

```bash
wc README.txt
```

`wc` (*word count*) prints three numbers for a file: lines, words and bytes, then the name.
Options pick one:

| Option | Counts |
|---|---|
| `-l` | lines |
| `-w` | words |
| `-c` | bytes |

Options usually come before the arguments: `wc -l README.txt`.

## Your turn

Print the size of `README.txt` in bytes, and nothing else, using `wc` with the right option.

> BSD note: on a Mac, `wc` pads its numbers with spaces on the left. GNU `wc` on Linux
> doesn't. Both say the same thing.

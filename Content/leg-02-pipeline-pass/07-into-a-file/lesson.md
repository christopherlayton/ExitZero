# Into a File

Instead of the screen, stdout can go to a file:

- **`> FILE`** sends stdout into FILE, **replacing** whatever was in it.
- **`>> FILE`** **appends**: it adds to the end.

```bash
echo "first" > log.txt     # log.txt holds: first
echo "second" >> log.txt   # log.txt holds: first, second
echo "third" > log.txt     # log.txt holds just: third
```

With `>` the shell empties the file *before* the command runs, so `sort list > list` leaves
you an empty file. Write to a new name instead.

## Your turn

Make a file `towns.txt` that holds 2019's towns (each once, sorted), followed by 2021's
towns (each once, sorted). The script should print nothing.

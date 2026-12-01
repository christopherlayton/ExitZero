# Variables

A **variable** holds a value under a name:

```bash
trip="Black Hills"
year=2019
echo "In $year Mags went to $trip."
```

Two rules catch everyone:

- **No spaces around `=`.** `trip = "Black Hills"` runs a command called `trip` with the
  arguments `=` and `Black Hills`.
- **`$` gets the value back out.** `echo trip` prints the word `trip`; `echo $trip` prints
  what's in it.

A value with a space needs quotes when you set it, or the shell sees two words.

## Your turn

Set `trip` to `Black Hills` and `year` to `2019`, then print exactly:
`In 2019 Mags went to Black Hills.`

> zsh note: setting and using variables works the same in zsh.

# Loops

Four hundred photos, one at a time: that's a job for a **loop**.

```bash
for year in 2005 2006 2007; do
  echo "$year"
done

while IFS= read -r line; do
  echo "got: $line"
done < notes.txt
```

- **`for NAME in LIST; do …; done`** runs once for each word in the list. Globs make
  great lists: `for f in photos/*.jpg`.
- **`while COMMAND; do …; done`** repeats while the command succeeds. With `read`, that's
  once per line of input.
- **`until COMMAND`** is `while` turned round: it repeats until the command succeeds.
- **`break`** leaves a loop; **`continue`** skips to the next turn.

> zsh note: loops are written the same way in zsh (zsh also has shorter forms, like
> `for f in *.jpg; print $f`).

Answer the questions to carry on.

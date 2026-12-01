# Copy and Move

- **`cp FROM TO`** copies a file. The original stays where it was.
- **`mv FROM TO`** moves it. The original is gone. `mv` also **renames**: `mv old.txt new.txt`.

If `TO` is a folder that exists, the file goes inside it with the same name:

```bash
cp notes.txt archive/      # archive/notes.txt
mv draft.txt final.txt     # renamed
```

Careful: if `TO` is a file that already exists, `cp` and `mv` **replace it without asking**.
`-i` makes them ask first.

## Your turn

1. Make two folders, `backup` and `tools`.
2. Copy `README.txt` into `backup`.
3. Move `scripts/where.sh` into `tools`.

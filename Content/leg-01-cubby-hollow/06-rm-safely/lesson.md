# rm, Carefully

**`rm FILE`** deletes a file. There's no Trash on the command line: it's gone for good. So:

- Look before you delete: run `ls` on exactly what you're about to remove.
- Name files one by one until you're sure of yourself.
- `rm -i` asks before each file.
- **`rmdir FOLDER`** removes a folder, but only if it's empty. That's a built-in safety net.
- `rm -r FOLDER` removes a folder and *everything in it*. Use it rarely, and never with a path
  you haven't checked.

## Your turn

Someone left a `junk` folder. Delete the three `.tmp` files in it, keep `keep-me.txt`, and
remove the folder `junk/empty`, which is empty. Everything else stays.

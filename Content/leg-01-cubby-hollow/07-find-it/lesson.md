# Find It

`ls` shows one folder. **`find`** walks a whole tree, every folder inside folders, and
prints the path of everything that matches:

```bash
find . -name README.txt      # search from here
find 2008 -type d            # only folders (d), under 2008
```

`-name` takes a name, and can use `*` as a wildcard if you quote it: `find . -name '*.JPG'`.

## Your turn

Print the path of every `notes.txt` under the `2019` folder.

> `find` prints things in the order it meets them on disk, which isn't always alphabetical.
> The checks don't mind the order.

> GNU note: Linux's `find` lets you leave out the folder (`find -name x` searches `.`). The
> Mac's BSD `find` needs it.

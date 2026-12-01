# Make a Home

Time to start tidying. First, somewhere to put things.

- **`mkdir NAME`** makes a folder. On its own it fails if the folder above doesn't exist yet.
- **`mkdir -p a/b/c`** makes every folder on the path that's missing, and doesn't complain
  about ones that already exist.
- **`touch FILE`** makes an empty file (or, for a file that exists, updates its time).

```bash
mkdir -p archive/2005
touch archive/README.txt
```

## Your turn

Make a folder `sorted`, with `2019` inside it and `photos` inside that, and an empty
`README.txt` directly inside `sorted`.

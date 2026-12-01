# Safely, with -print0

`xargs` turns lines of input into arguments for a command: `find … | xargs rm`. But by
default it splits at spaces too, so a file called `old notes.tmp` becomes two (wrong)
names.

The fix is to separate names with the one character no file name can contain, the NUL
byte:

```bash
find . -name '*.tmp' -print0 | xargs -0 rm
```

## Your turn

Someone left `.tmp` files all over the drive, some with spaces in their names. Delete every
one, and nothing else.

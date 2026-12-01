# zmv

Renaming a whole folder of files is a loop in Bash. zsh has a function for it, **zmv**,
which you load once with `autoload -Uz zmv`:

```zsh
zmv '(*).jpeg' '$1.jpg'        # every .jpeg becomes .jpg
zmv -n '(*).jpeg' '$1.jpg'     # -n: only show what it would do
```

Brackets in the pattern capture, and `$1`, `$2` … put the captured text into the new
name. Keep both in single quotes so zmv, not the shell, reads them. zmv refuses to run
if two files would end up with the same name.

## Your turn

`photos/` holds camera files named `IMG_0042.JPG`. Rename every `IMG_NNNN.JPG` to
`2019-NNNN.jpg`. Leave the other files alone.

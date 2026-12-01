# Hidden Files

A file or folder whose name starts with `.` is **hidden**: plain `ls` doesn't show it.
Settings files are usually hidden, like `.zshrc` in your home folder.

```bash
ls -a      # all, including hidden ones (and . and ..)
ls -la     # all, in the long format
```

Nothing about a hidden file is secret or protected. It's just left out of listings to keep
them tidy.

## Your turn

There's a hidden file at the top of the drive that plain `ls` doesn't show. Find it with
`ls -a` (try it with **Run**), then make your script print what's in it.

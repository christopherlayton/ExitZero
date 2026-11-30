# What's on the Drive

The glovebox drive is plugged in, and the shell is sitting in its top folder. Time to look around.

**`ls`** lists what's in a folder. A **script** is just commands written in a file, run one after another, so a script with `ls` in it lists the folder it runs in:

```bash
#!/usr/bin/env bash
ls
```

The first line, starting `#!` (a "shebang"), says which shell should run the file. Lines starting `#` are comments: the shell skips them. You'll meet the shebang properly at Shebang Springs.

## Your turn

Write a script that lists what's on the drive. Press **Run** as often as you like to try things (it's free), then **Check**.

> zsh note: `ls` is a program, not part of the shell, so it behaves the same in zsh and Bash. On a Mac it's the BSD `ls`; Linux has GNU `ls`, whose options differ a little.

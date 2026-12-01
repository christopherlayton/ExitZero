# Paths

The drive is a jumble, and before tidying it you need a way to point at things. Every file
and folder has a **path**: the folders you pass through to reach it, separated by `/`.

- An **absolute path** starts at the very top of the disk, the *root*, written `/`:
  `/Users/mags/glovebox/2019/notes.txt`. It means the same thing wherever you are.
- A **relative path** starts from the current folder: `2019/notes.txt`.

Three shortcuts appear everywhere:

| Path | Means |
|---|---|
| `.` | this folder |
| `..` | the folder one level up |
| `~` | your home folder |

So from `/Users/mags/glovebox/2019`, the path `../README.txt` is
`/Users/mags/glovebox/README.txt`.

> A path with a space in it needs quotes, or the shell sees two words:
> `cd "2019/2019 - Black Hills"`. Quote Canyon explains why.

Answer the questions to carry on.

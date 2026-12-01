# From Finder to Shell

Everything you do with the mouse in Finder has a command. Here's someone tidying the top of
the glovebox drive in Finder:

{{gui}}

| In Finder | In the shell |
|---|---|
| File ▸ New Folder | `mkdir NAME` |
| Drag into a folder | `mv FILE FOLDER/` |
| ⌥-drag (copy) | `cp FILE FOLDER/` |
| Rename | `mv OLD NEW` |
| Move to Trash | `rm FILE` (no Trash: gone for good) |

## Your turn

Write the commands that end with the same result as the Finder steps above.

> Finder hides some files (anything starting with `.`) and doesn't show file extensions unless
> you ask it to. The shell always shows the real names.

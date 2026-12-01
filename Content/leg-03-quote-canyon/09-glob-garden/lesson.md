# Glob Garden

The glovebox photos are named every which way: `IMG_0042.JPG`, `img_42.jpeg`,
`photo 3.jpg`. One glob can catch them all if you use **character classes**: `[jJ]` matches
one character, either `j` or `J`.

In the garden, files light up as the real shell matches them. Switch between Bash and zsh
to see how they differ when nothing matches, and try `**`.

## Then

A `photos` folder has been made for you with the same files. Print every photo in it, one
per line, with one glob: every `.jpg`, `.JPG`, `.jpeg` and `.JPEG`, but not the hidden one
or `notes.txt`.

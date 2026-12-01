# An Alias of Your Own

An alias is a shortcut for the start of a command line: `alias ll='ls -l'` means typing
`ll photos` runs `ls -l photos`. The single quotes keep the text exactly as written until
the alias is used.

## Your turn

Your script's home folder is a fresh one. Add a line to `~/.zshrc` that defines an alias
`trips` which lists the trip folders with `ls -d 20*/*/`. The Check starts a new
interactive zsh (`zsh -i -c trips`) in the drive folder and compares.

To get a line with quotes into a file, quote the whole line the *other* way:
`print -r -- "alias x='…'" >> ~/.zshrc`.

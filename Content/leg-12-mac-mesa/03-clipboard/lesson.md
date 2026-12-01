# The Clipboard

`pbcopy` puts its standard input on the clipboard, ready to paste anywhere with ⌘V, and
`pbpaste` prints what's there. So any command's output is one pipe away from an email:

```bash
pwd | pbcopy
pbpaste | wc -l
```

## Your turn

Put the number of trips on the drive (just the number, no spaces) on the clipboard, then
print the clipboard with `pbpaste`. (The clipboard here is a stand-in, a file in your fake
home.)

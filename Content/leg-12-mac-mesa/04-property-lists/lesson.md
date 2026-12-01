# Property Lists

macOS keeps settings in **property lists**, `.plist` files of keys and values (XML, JSON
or a binary form). `plutil` reads and edits them without an editor:

```bash
plutil -p file.plist                         # show it all, readably
plutil -extract KEY raw file.plist           # print one value
plutil -replace KEY -string "text" file.plist
plutil -insert KEY -integer 42 file.plist
plutil -lint file.plist                      # is it valid?
```

## Your turn

`van.plist` describes the van. Print its `odometer`, then change its `owner` to `You`,
then print the owner again:

```text
184302
You
```

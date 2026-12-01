# Her Favourite Shot

`favourites/come back here.tiff` is the only real image on the drive. `sips -g` reads an
image's properties:

```bash
$ sips -g pixelWidth -g creation photo.tiff
/full/path/photo.tiff
  pixelWidth: 160
  creation: 2011:10:27 06:58:12
```

The first line is always the file's path, so pick out what you need with awk. (`sips -Z
64 in.tiff --out small.tiff` would make a 64-pixel thumbnail; it keeps the format unless
you add `-s format png`.)

## Your turn

Print the shot's size, the date and time it was taken (with dashes in the date), and the
trip folder whose photos were taken that day:

```text
160x120
2011-10-27 06:58:12
2011 - …
```

# What Is It?

Two questions you'll ask about any jumble of files:

- **How big?** `du -sh FOLDER` (*disk usage*, **s**ummary, **h**uman-readable) prints one
  total, like `48K 2019`. Without `-s` it lists every folder inside too.
- **What is it?** `file NAME` looks *inside* the file and guesses its type, whatever its
  name says: `ASCII text`, `JPEG image data`, `Bourne-Again shell script`…

## Your turn

Print how much space the `2019` folder takes, then what kind of file `README.txt` is.

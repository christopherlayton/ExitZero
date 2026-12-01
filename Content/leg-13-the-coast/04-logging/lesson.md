# Logging

Progress messages belong on stderr, so they never get mixed into the output someone
pipes onward. A small function keeps them in one place, and an option switches them on:

```bash
log() {
  if (( verbose )); then echo "[info] $*" >&2; fi
}
```

## Your turn

Take an optional `-v` and a year. Print the number of trips that year on stdout. With
`-v`, also log `[info] counting trips in YEAR` on stderr first. Without `-v`, stderr stays
empty.

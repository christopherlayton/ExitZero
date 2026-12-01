# Fail Loudly

A one-line function makes every check short and every message alike:

```bash
die() {
  echo "trips: $*" >&2
  exit 1
}
[[ -r $file ]] || die "can't read $file"
```

## Your turn

Given a year, print how many trips it has. If there's no folder for that year, call `die`
with `no trips in YEAR`, so it prints `trips: no trips in YEAR` on stderr and exits 1.
(There was no trip in 2020.)

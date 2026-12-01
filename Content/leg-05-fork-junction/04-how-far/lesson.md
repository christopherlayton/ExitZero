# How Far?

For numbers, **`(( … ))`** reads naturally: `(( miles > 1000 ))`, `(( days == 7 ))`. It
exits 0 when the comparison is true, so `if` can use it:

```bash
if (( miles > 1000 )); then
  echo "long"
elif (( miles > 300 )); then
  echo "medium"
else
  echo "short"
fi
```

## Your turn

`$1` is a trip's length in miles. Print `long haul` for more than 1000, `road trip` for
more than 300 (up to 1000), and `day trip` otherwise.

> `(( ))` works in Bash and zsh. In plain `sh` you'd write `[ "$1" -gt 1000 ]`.

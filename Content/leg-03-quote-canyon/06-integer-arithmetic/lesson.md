# Whole Numbers Only

**`$(( expression ))`** does arithmetic: `+ - * / %` and brackets. Inside it, variable
names don't need `$`:

```bash
miles=1234
echo $(( miles * 2 ))     # 2468
echo $(( miles % 100 ))   # 34, the remainder
```

**Bash arithmetic is whole numbers only.** `$(( 7 / 2 ))` is `3`: the fraction is dropped,
not rounded. For decimals, Bash scripts call another tool (`awk`, or `bc`).

> zsh note: zsh can do decimals: `$(( 7 / 2.0 ))` is `3.5` in zsh, but an error in Bash.

## Your turn

The variables `miles` and `days` are set for you. Print two lines:

```text
Total: 1234 miles in 9 days
About 137 miles a day
```

using the variables and `$(( ))`, so it would still be right for other numbers.

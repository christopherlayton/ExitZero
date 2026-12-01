# Sort and Uniq

- **`sort`** puts lines in order.
- **`uniq`** drops a line that's the same as the one *just before it*.

That second point trips everyone up: `uniq` only spots **neighbouring** repeats. To get each
value once, sort first so the repeats sit together:

```bash
... | sort | uniq
```

(`sort -u` does both in one step. Both are fine here.)

## Your turn

Print each town Mags bought fuel in during 2019, once each, in alphabetical order.

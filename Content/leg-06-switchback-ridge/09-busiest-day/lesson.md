# The Busiest Day

Every photo on the drive (they're not really photos) holds a line saying when it was taken:

```text
not really a photo: Black Hills 2019 #575
Taken: 2019-06-11
```

A loop can visit all four hundred, and a whole loop can be piped like a single command:

```bash
for f in 20*/*/photos/*; do
  grep '^Taken:' "$f"
done | sort | uniq -c | sort -rn | head -n 1
```

## Your turn

Print the day with the most photos on any trip, with its count, the way `uniq -c` prints
it.

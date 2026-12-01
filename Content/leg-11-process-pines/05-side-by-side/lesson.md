# Side by Side

Counting one year's photos doesn't need the other year's count, so the two can run at the
same time. Background jobs can't hand a variable back (they're subshells), so each one
writes its answer to a file, and the script `wait`s for both before reading them.

## Your turn

Count the photos (files inside the `photos` folders) of 2009 and of 2010, **each in the
background**, then wait and print:

```text
2009: 31
2010: …
```

`find 2009 -path '*/photos/*' -type f | wc -l` counts one year (BSD `wc` pads the number
with spaces; `tr -d ' '` removes them).

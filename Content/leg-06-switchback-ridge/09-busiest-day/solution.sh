#!/usr/bin/env bash
# Which day has the most photos? Print it with its count, as uniq -c does.
for f in 20*/*/photos/*; do
  grep '^Taken:' "$f"
done | sort | uniq -c | sort -rn | head -n 1

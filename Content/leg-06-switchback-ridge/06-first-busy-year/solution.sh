#!/usr/bin/env bash
# Print: First year with 3 trips: YEAR  (the first one, then stop)
for year in 20*/; do
  n=$(ls "$year" | wc -l)
  if (( n == 3 )); then
    echo "First year with 3 trips: $(basename "$year")"
    break
  fi
done

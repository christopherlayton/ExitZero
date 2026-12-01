#!/bin/bash
# Print COUNT PLACE for every place visited more than once, most first.
for trip in 20*/*/; do
  trip=${trip%/}
  echo "${trip#*/* - }"
done | sort | uniq -c | while read -r count place; do
  if [ "$count" -gt 1 ]; then
    echo "$count $place"
  fi
done | sort -k1,1nr -k2

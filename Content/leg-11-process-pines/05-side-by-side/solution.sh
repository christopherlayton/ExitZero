#!/usr/bin/env bash
# Count 2009's and 2010's photos in the background, wait, then print YEAR: N for each.
for year in 2009 2010; do
  find "$year" -path '*/photos/*' -type f | wc -l | tr -d ' ' > "$year.count" &
done
wait
for year in 2009 2010; do
  echo "$year: $(< "$year.count")"
done

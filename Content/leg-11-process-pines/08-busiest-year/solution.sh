#!/usr/bin/env bash
# Count every year's photos in parallel; print YEAR COUNT for the year(s) with the most.
for dir in 20*/; do
  year=${dir%/}
  find "$year" -path '*/photos/*' -type f | wc -l | tr -d ' ' > "$year.count" &
done
wait
max=0
for f in *.count; do
  n=$(< "$f")
  if (( n > max )); then max=$n; fi
done
for f in *.count; do
  if (( $(< "$f") == max )); then echo "${f%.count} $max"; fi
done

#!/usr/bin/env bash
# Count the campsites: lines of campsites.txt that aren't comments.
count=0
grep -v '^#' campsites.txt | while IFS= read -r _; do
  count=$((count + 1))
done
echo "$count campsites"

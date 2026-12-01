#!/usr/bin/env bash
# Count the campsites: lines of campsites.txt that aren't comments.
count=0
while IFS= read -r _; do
  count=$((count + 1))
done < <(grep -v '^#' campsites.txt)
echo "$count campsites"

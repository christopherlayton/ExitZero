#!/usr/bin/env bash
# For each campsite, work out a score out of 10, then print the best one.
grep -v '^#' campsites.txt | while IFS='|' read -r name rating; do
  rating=$(echo "$rating" | tr -d ' ')
  score=0
  # Set score from rating here (N/5 doubled, N/10 as it is, two points a star).

  echo "$score $name"
done | sort -rn | head -n 1

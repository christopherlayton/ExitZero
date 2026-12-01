#!/usr/bin/env bash
# Print COUNT PLACE for every place visited more than once, most first.
declare -A visits
for trip in 20*/*/; do
  trip=${trip%/}
  place=${trip#*/* - }
  visits[$place]=$(( ${visits[$place]:-0} + 1 ))
done
for place in "${!visits[@]}"; do
  if (( visits["$place"] > 1 )); then
    echo "${visits[$place]} $place"
  fi
done | sort -k1,1nr -k2

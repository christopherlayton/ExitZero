#!/usr/bin/env bash
# Print "Trips in YEAR:" and each trip folder's name. YEAR is $1, or 2024.
year=${1:-2024}
echo "Trips in $year:"
for trip in "$year"/*/; do
  trip=${trip%/}
  echo "${trip#*/}"
done

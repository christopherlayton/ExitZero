#!/usr/bin/env bash
# For each year folder, print: YEAR: N trips
for year in 20*/; do
  n=$(ls "$year" | wc -l)
  echo "$(basename "$year"): $((n)) trips"
done

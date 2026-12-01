#!/usr/bin/env bash
# visited TOWN YEAR: succeed if TOWN is in that year's fuel receipts (print nothing)
visited() {
  grep -q ",$1," "receipts/fuel-$2.csv"
}

for town in Kanab Moab; do
  if visited "$town" 2019; then echo "$town 2019: yes"; else echo "$town 2019: no"; fi
done

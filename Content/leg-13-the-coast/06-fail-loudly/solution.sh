#!/usr/bin/env bash
# YEAR: print the number of trips, or die "no trips in YEAR" (stderr, exit 1).
die() {
  echo "trips: $*" >&2
  exit 1
}

year=${1-}
[[ -d $year ]] || die "no trips in $year"
trips=( "$year"/*/ )
echo "${#trips[@]}"

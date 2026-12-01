#!/usr/bin/env bash
# rename [-n] FOLDER: rename every photo in FOLDER to YYYY-MM-DD_NNN.jpg, by its Taken: date.
set -euo pipefail

usage() {
  echo "Usage: rename [-n] FOLDER"
}

# 1. Arguments
dry_run=0
while getopts ":n" opt; do
  case $opt in
    n) dry_run=1 ;;
    *) usage >&2; exit 2 ;;
  esac
done
shift $(( OPTIND - 1 ))
if (( $# != 1 )); then
  usage >&2
  exit 2
fi
folder=$1
if [[ ! -d $folder ]]; then
  echo "rename: no such folder: $folder" >&2
  exit 1
fi

# 2-3. Dry run, or rename
declare -A seen
count=0
for photo in "$folder"/*; do
  [[ -f $photo ]] || continue
  day=$(awk '/^Taken:/ { print $2 }' "$photo")
  seen[$day]=$(( ${seen[$day]:-0} + 1 ))
  new=$(printf '%s_%03d.jpg' "$day" "${seen[$day]}")
  echo "${photo##*/} -> $new"
  if (( ! dry_run )); then
    mv -- "$photo" "$folder/$new"
  fi
  count=$(( count + 1 ))
done

# 4. Report
if (( dry_run )); then
  echo "Would rename $count photos"
else
  echo "Renamed $count photos"
fi

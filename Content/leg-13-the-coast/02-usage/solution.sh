#!/usr/bin/env bash
# trips YEAR: list a year's trip folders. Usage line on misuse (stderr, exit 2) and -h.
usage() {
  echo "Usage: trips YEAR"
}

if [[ $# -ne 1 ]]; then
  usage >&2
  exit 2
fi
if [[ $1 == -h ]]; then
  usage
  exit 0
fi
for trip in "$1"/*/; do
  trip=${trip%/}
  echo "${trip#*/}"
done

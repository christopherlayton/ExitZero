#!/usr/bin/env bash
# Load triplib.sh, add per_night TRIP, and print the trip with the most miles a night:
#   N miles a night: TRIPNAME
# shellcheck source=/dev/null
source triplib.sh
per_night() {
  echo $(( $(miles "$1") / $(nights "$1") ))
}
for t in 20*/*/; do
  echo "$(per_night "$t") $(basename "$t")"
done | sort -rn | head -n 1 | sed 's/ / miles a night: /'

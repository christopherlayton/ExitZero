#!/usr/bin/env bash
# shebang [-n] [-v] [-o FILE]: Mags's whole route, from the glovebox drive.
set -euo pipefail

usage() {
  echo "Usage: shebang [-n] [-v] [-o FILE]"
}

# 1. Usage
dry_run=0
verbose=0
out=""
while getopts ":nvo:h" opt; do
  case $opt in
    n) dry_run=1 ;;
    v) verbose=1 ;;
    o) out=$OPTARG ;;
    h) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done

# 6. Logging
log() {
  if (( verbose )); then echo "[info] $*" >&2; fi
}

# 2-4. The report: the route, the totals, come back here
report() {
  local notes trip n m trips=0 nights=0 miles=0
  for notes in 20*/*/notes.txt; do
    trip=${notes%/notes.txt}
    trip=${trip#*/}
    n=$(awk -F': ' '/^Nights:/ { print $2 }' "$notes")
    m=$(awk -F': ' '/^Miles:/ { print $2 }' "$notes")
    echo "$trip: $n nights, $m miles"
    trips=$(( trips + 1 ))
    nights=$(( nights + n ))
    miles=$(( miles + m ))
  done
  log "read $trips trips"
  echo "$trips trips, $nights nights, $miles miles"

  local taken day photo place
  taken=$(sips -g creation "favourites/come back here.tiff" | awk '/creation:/ { print $2 }')
  day=${taken//:/-}
  log "favourite shot taken $day"
  photo=$(grep -rl "Taken: $day" 20*/*/photos)
  photo=${photo%%$'\n'*}
  place=${photo#*/}
  place=${place%%/*}
  echo "Come back here: ${place#* - } (${place%% - *})"
}

# 5. Write it down
if [[ -n $out ]]; then
  if (( dry_run )); then
    echo "Would write $out"
  else
    report > "$out"
    log "wrote $out"
  fi
else
  report
fi

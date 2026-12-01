#!/usr/bin/env bash
# [-v] YEAR: print the number of trips; with -v, log "[info] counting trips in YEAR" to stderr.
verbose=0
if [[ ${1-} == -v ]]; then
  verbose=1
  shift
fi
year=$1

log() {
  if (( verbose )); then echo "[info] $*" >&2; fi
}

log "counting trips in $year"
trips=( "$year"/*/ )
echo "${#trips[@]}"

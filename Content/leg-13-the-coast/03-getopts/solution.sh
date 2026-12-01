#!/usr/bin/env bash
# Options: -n (dry run), -v (verbose), -o FILE. Print the settings, then the other arguments.
dry_run=0
verbose=0
out=""
while getopts ":nvo:" opt; do
  case $opt in
    n) dry_run=1 ;;
    v) verbose=1 ;;
    o) out=$OPTARG ;;
    *) echo "Usage: script [-n] [-v] [-o FILE] ARGS…" >&2; exit 2 ;;
  esac
done
shift $(( OPTIND - 1 ))
echo "dry_run=$dry_run verbose=$verbose out=$out"
echo "args: $*"

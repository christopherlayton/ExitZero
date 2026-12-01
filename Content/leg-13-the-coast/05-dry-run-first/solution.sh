#!/usr/bin/env bash
# [-n] Remove every .tmp file here (with -n, only say what would go).
dry_run=0
if [[ ${1-} == -n ]]; then dry_run=1; fi
for f in *.tmp; do
  [[ -e $f ]] || continue
  if (( dry_run )); then
    echo "would remove $f"
  else
    rm -- "$f"
    echo "removed $f"
  fi
done

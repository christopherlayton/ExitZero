#!/usr/bin/env bash
# Scratch folder from mktemp -d, removed by a trap on EXIT.
# Save all receipt towns there, then print how many different towns there are.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tail -q -n +2 receipts/*.csv | cut -d, -f2 > "$tmp/towns"
n=$(sort -u "$tmp/towns" | wc -l)
echo $((n))

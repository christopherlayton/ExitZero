#!/usr/bin/env bash
# For every 2019 receipt (no header), print: TOWN: GALLONS gallons
while IFS=, read -r _ town _ gallons _ _; do
  echo "$town: $gallons gallons"
done < <(tail -n +2 receipts/fuel-2019.csv)

#!/usr/bin/env bash
miles=$1
# long haul (> 1000), road trip (> 300), otherwise day trip
if (( miles > 1000 )); then
  echo "long haul"
elif (( miles > 300 )); then
  echo "road trip"
else
  echo "day trip"
fi

#!/usr/bin/env bash
# Print "found NAME" if $1 is a file, "no NAME" if not.
if [ -f "$1" ]; then
  echo "found $1"
else
  echo "no $1"
fi

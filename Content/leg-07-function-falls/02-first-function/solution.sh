#!/usr/bin/env bash
# nights TRIP: print the number of nights from TRIP/notes.txt
nights() {
  grep '^Nights:' "$1/notes.txt" | cut -d' ' -f2
}

nights "2019/2019 - Black Hills"

#!/usr/bin/env bash
# Put the number of trips on the clipboard, then print the clipboard.
trips=( 20*/*/ )
echo "${#trips[@]}" | pbcopy
pbpaste

#!/usr/bin/env bash
# Put every trip folder (20*/*/) in an array; print the count, the first and the last.
trips=( 20*/*/ )
echo "${#trips[@]} trips"
first=${trips[0]}
last=${trips[-1]}
echo "First: ${first%/}"
echo "Last: ${last%/}"

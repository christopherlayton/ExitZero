#!/usr/bin/env bash
# Print the line for the week with the highest price in gasoline-weekly.csv.
tail -n +2 gasoline-weekly.csv | sort -t, -k2 -n | tail -n 1

#!/usr/bin/env bash
# Print 2019's most visited fuel town, with its count.
tail -n +2 receipts/fuel-2019.csv | cut -d, -f2 | sort | uniq -c | sort -rn | head -n 1

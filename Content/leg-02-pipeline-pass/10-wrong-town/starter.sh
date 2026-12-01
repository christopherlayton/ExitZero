#!/usr/bin/env bash
# Print 2019's most visited fuel town, with its count.
cut -d, -f2 receipts/fuel-2019.csv | sort | uniq -c | sort -n | head -n 1

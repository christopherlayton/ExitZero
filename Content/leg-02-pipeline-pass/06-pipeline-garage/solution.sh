#!/usr/bin/env bash
# Every 2019 fuel town with its number of stops, most visited first.
tail -n +2 receipts/fuel-2019.csv | cut -d, -f2 | sort | uniq -c | sort -rn

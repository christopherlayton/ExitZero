#!/usr/bin/env bash
# Write 2019's towns (once each, sorted) to towns.txt,
# then add 2021's towns (once each, sorted) to the end.
tail -n +2 receipts/fuel-2019.csv | cut -d, -f2 | sort | uniq > towns.txt
tail -n +2 receipts/fuel-2021.csv | cut -d, -f2 | sort | uniq >> towns.txt

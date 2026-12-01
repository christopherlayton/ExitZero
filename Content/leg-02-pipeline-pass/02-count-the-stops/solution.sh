#!/usr/bin/env bash
# How many fuel stops are in receipts/fuel-2019.csv (not counting the header)?
tail -n +2 receipts/fuel-2019.csv | wc -l

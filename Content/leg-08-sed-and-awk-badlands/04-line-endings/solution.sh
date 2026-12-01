#!/usr/bin/env bash
# Write fuel-2016-unix.csv: receipts/fuel-2016.csv without the \r at the ends of lines.
sed $'s/\r$//' receipts/fuel-2016.csv > fuel-2016-unix.csv

#!/usr/bin/env bash
# Each 2019 fuel town, once, in alphabetical order.
tail -n +2 receipts/fuel-2019.csv | cut -d, -f2 | sort | uniq

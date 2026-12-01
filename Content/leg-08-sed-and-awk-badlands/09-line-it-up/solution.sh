#!/usr/bin/env bash
# The three cheapest 2019 fill-ups by price (field 5), cheapest first, lined up with column -t -s,
tail -n +2 receipts/fuel-2019.csv | sort -t, -k5,5 -n | head -n 3 | column -t -s,

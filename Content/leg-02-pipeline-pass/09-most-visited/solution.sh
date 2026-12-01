#!/usr/bin/env bash
# Which town had the most fuel stops, over all the years? Print its count and name.
tail -q -n +2 receipts/*.csv | cut -d, -f2 | sort | uniq -c | sort -rn | head -n 1

#!/usr/bin/env bash
# Print the town of every 2019 fuel stop (no header).
tail -n +2 receipts/fuel-2019.csv | cut -d, -f2

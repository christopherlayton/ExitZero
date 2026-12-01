#!/usr/bin/env bash
# 1. The first three 2019 receipts, without the header.
# 2. The last 2019 receipt.
tail -n +2 receipts/fuel-2019.csv | head -n 3
tail -n 1 receipts/fuel-2019.csv

#!/usr/bin/env bash
# Copy receipts/fuel-2019.csv to utah.csv, then change ,UT, to ,Utah, in utah.csv in place.
cp receipts/fuel-2019.csv utah.csv
sed -i '' 's/,UT,/,Utah,/g' utah.csv

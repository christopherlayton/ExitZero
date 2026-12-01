#!/usr/bin/env bash
# How many receipts (all years) have a US-style date like 07/04/2019? Print the number.
n=$(grep -hE '^[0-9]{2}/[0-9]{2}/[0-9]{4},' receipts/*.csv | wc -l)
echo $((n))

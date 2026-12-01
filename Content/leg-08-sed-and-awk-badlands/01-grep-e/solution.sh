#!/usr/bin/env bash
# How many fuel stops (all years) were in UT or AZ? Print the number.
n=$(grep -hE ',(UT|AZ),' receipts/*.csv | wc -l)
echo $((n))

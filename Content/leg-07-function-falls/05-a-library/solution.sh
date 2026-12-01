#!/usr/bin/env bash
# Load triplib.sh and print: Black Hills: M miles in N nights
# shellcheck source=/dev/null
source triplib.sh
t="2019/2019 - Black Hills"
echo "Black Hills: $(miles "$t") miles in $(nights "$t") nights"

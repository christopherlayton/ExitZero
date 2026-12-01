#!/usr/bin/env bash
# Print: Mags took N trips in 2019.  (count the folders in 2019 with a command)
trips=$(ls 2019 | wc -l)
echo "Mags took $((trips)) trips in 2019."

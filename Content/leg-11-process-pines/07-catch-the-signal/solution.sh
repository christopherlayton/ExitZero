#!/usr/bin/env bash
# On TERM: print Packing up and exit 0. Then print Driving and send yourself TERM.
trap 'echo "Packing up"; exit 0' TERM
echo "Driving"
kill -TERM $$
echo "Still driving"

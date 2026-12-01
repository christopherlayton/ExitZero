#!/usr/bin/env bash
# where.sh - print which trip a folder is from.
# Written for the 2011 trip to Death Valley. Run it inside a trip folder.
cd "2011/2011 - Death Valley" || exit
echo "This trip is: $(basename "$PWD")"

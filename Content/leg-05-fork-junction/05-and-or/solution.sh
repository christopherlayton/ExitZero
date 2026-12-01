#!/usr/bin/env bash
# 1. mkdir backup, copy README.txt into it, print "backed up": each only if the last worked
# 2. cd nowhere (hide the error); print "no such folder" if it fails
mkdir -p backup && cp README.txt backup/ && echo "backed up"
cd nowhere 2> /dev/null || echo "no such folder"

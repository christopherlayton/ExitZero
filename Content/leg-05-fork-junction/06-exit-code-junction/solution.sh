#!/usr/bin/env bash
# One line: print "README is here" if README.txt is a file, otherwise "no README".
[ -f README.txt ] && echo "README is here" || echo "no README"

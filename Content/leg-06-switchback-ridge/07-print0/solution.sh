#!/usr/bin/env bash
# Delete every .tmp file on the drive (some have spaces in their names).
find . -name '*.tmp' -print0 | xargs -0 rm

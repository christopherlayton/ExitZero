#!/usr/bin/env bash
# Print every photo in photos/ (jpg/JPG/jpeg/JPEG, not hidden), one per line, with one glob.
printf '%s\n' photos/*.[jJ][pP]*[gG]

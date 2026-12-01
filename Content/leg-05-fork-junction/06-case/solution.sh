#!/usr/bin/env bash
# Print the rating in $1 as a score out of 10: N/5 doubled, N/10 as it is, two points a star.
# Anything else: print "unknown rating" and exit 1.
case "$1" in
  */5)
    n=$(echo "$1" | cut -d/ -f1)
    echo $(( n * 2 )) ;;
  */10)
    echo "$1" | cut -d/ -f1 ;;
  \**)
    stars=$(printf '%s' "$1" | wc -c)
    echo $(( stars * 2 )) ;;
  *)
    echo "unknown rating"
    exit 1 ;;
esac

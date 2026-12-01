#!/usr/bin/env bash
total() {
  return $(( $1 + $2 ))
}
total 200 100
echo "Total: $?"

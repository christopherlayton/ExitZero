#!/usr/bin/env bash
total() {
  echo $(( $1 + $2 ))
}
echo "Total: $(total 200 100)"

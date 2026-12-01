#!/usr/bin/env bash
# Test weeks with a tiny assert_eq harness.
weeks() {
  echo $(( $1 / 7 ))
}

passed=0
failed=0

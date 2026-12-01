#!/usr/bin/env bash
# Test weeks with a tiny assert_eq harness.
weeks() {
  echo $(( $1 / 7 ))
}

passed=0
failed=0

assert_eq() {
  if [[ $2 == "$1" ]]; then
    echo "ok $3"
    passed=$(( passed + 1 ))
  else
    echo "FAIL $3: expected $1, got $2"
    failed=$(( failed + 1 ))
  fi
}

assert_eq 2 "$(weeks 14)" "14 nights"
assert_eq 2 "$(weeks 20)" "20 nights"
assert_eq 0 "$(weeks 6)" "6 nights"
echo "$passed passed, $failed failed"
exit "$failed"

# A Tiny Test Harness

You don't need a framework to test a shell function: call it, compare, count.

## Your turn

`weeks` turns nights into whole weeks. Write `assert_eq EXPECTED ACTUAL NAME`, which
prints `ok NAME` or `FAIL NAME: expected X, got Y`, then test `weeks` with 14 nights (2),
20 nights (2) and 6 nights (0). Finish with a summary, and exit with the number of
failures:

```text
ok 14 nights
ok 20 nights
ok 6 nights
3 passed, 0 failed
```

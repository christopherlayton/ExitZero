# Catch the Signal

`trap 'commands' SIGNAL` runs the commands when the signal arrives, instead of the usual
(usually: stopping). It's how a script tidies up when someone presses Ctrl-C (INT) or a
system shuts it down (TERM). KILL can't be trapped.

## Your turn

Write a script that sets a trap on TERM which prints `Packing up` and exits with status 0,
then prints `Driving`, then sends TERM to itself (`$$` is its own process ID). Anything
after that shouldn't run.

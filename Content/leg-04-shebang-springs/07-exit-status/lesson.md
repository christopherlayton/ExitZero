# Exit Status

Every command finishes with a number, its **exit status**: **0 means success**, anything
else means a kind of failure. The shell keeps the last one in **`$?`**.

A script's own status is the status of its last command, or whatever you give `exit`:
`exit 0` for success, `exit 1` (or another number) for failure. That's where this game's
name comes from.

Predict each `$?` in Bash.

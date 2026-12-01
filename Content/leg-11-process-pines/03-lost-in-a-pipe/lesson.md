# Lost in a Pipe

This script counts the campsites (lines of `campsites.txt` that aren't comments). It runs
without an error and prints `0 campsites`.

In Bash every part of a pipeline runs in a subshell, the `while` loop included. The loop
counts perfectly well, in its own copy of `count`, which disappears when the loop ends.

## Your turn

Fix it so it prints the real number, keeping the `while read` loop. Process
substitution, `< <(command)`, feeds the loop without a pipe, so it runs in the main shell.
(zsh runs the last part of a pipe in the main shell, so the original works there.)

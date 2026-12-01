# Stop That Job

`kill PID` sends a **signal**. With no option it's TERM (signal 15), a polite "please stop".
`kill -INT` is what Ctrl-C sends (2), and `kill -KILL` (9) can't be caught or ignored.

When a process is ended by a signal, its exit status is **128 + the signal's number**: 130
for Ctrl-C, 143 for TERM.

## Your turn

Start `sleep 30` in the background, stop it with `kill`, wait for it, and print the exit
status `wait` returns. The script has 5 seconds, so it can't just let the sleep finish.

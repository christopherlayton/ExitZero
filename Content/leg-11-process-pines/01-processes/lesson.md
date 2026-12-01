# Processes

Mags's photo script took an hour, one photo at a time. Process Pines is about running
things **side by side**.

Every command that isn't built into the shell runs as a **process**: a program with its
own memory and an ID number (PID). The shell that starts it is its parent.

- `cmd &` starts cmd in the **background**; the shell doesn't wait.
- `$$` is the shell's own PID, `$!` the PID of the last background job.
- `jobs` lists the background jobs; `wait` waits for them.
- `kill PID` sends a **signal** (TERM by default) asking a process to stop.
- `( … )`, every part of a Bash pipeline, and `cmd &` run in **subshells**: copies of the
  shell in new processes. Changes there (variables, `cd`) don't come back.
- A new program (`bash script.sh`, `python3`) gets only the **exported** variables.

`ps` lists processes. Inside Exit Zero's sandbox the real `ps` can't run, so a stand-in
shows only the shell that ran it and itself; at your own prompt, try `ps -f`.

Answer the questions to carry on.

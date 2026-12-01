# Permission Denied

where.sh was written for the 2011 Death Valley trip and is meant to run *inside* a trip
folder. At the prompt:

1. Go into `2011/2011 - Death Valley`.
2. Try running Mags's script: `../../scripts/where.sh`. Read what the shell says.
3. Look at its permissions with `ls -l`. The first column reads like `-rw-r--r--`:
   read and write for Mags, read for everyone else, and **no `x`**.
4. Add the execute permission with `chmod +x`, look again, and run it again.

It runs now, but its output is still wrong. That's the next stop's problem.

> Exit Zero's sandbox lets you change permissions only on its own copy of the drive.

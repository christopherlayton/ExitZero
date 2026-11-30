# Echo, Echo

`echo` prints its **arguments**, the words after the command name, with one space between them and a newline at the end:

```bash
echo Hello from the driveway
```

prints `Hello from the driveway`.

Before `echo` runs, the **shell** reads the whole line and splits it into words. That splitting is the shell's job, not echo's, and it explains a lot of surprises later on.

A word starting with `-` is often an **option**: a switch that changes what a command does, like `ls -l`.

**Predict** what each snippet prints, then lock in your answer. Each snippet then runs in real Bash, so you see what it actually printed.

> zsh note: zsh's `echo` also understands `-n`. A few other options and escape sequences differ between shells, which is why scripts that need exact output often use `printf` instead.

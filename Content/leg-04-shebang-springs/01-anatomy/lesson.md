# Anatomy of a Script

Mags's first script, `scripts/where.sh`, won't run. Before fixing it, the parts of a
script that you run like a command:

```bash
#!/usr/bin/env bash
# where.sh: print which trip a folder is from
echo "This trip is: $(basename "$PWD")"
```

1. **The shebang**, `#!` on the very first line, names the program that runs the file.
   `#!/usr/bin/env bash` means "whichever `bash` is first on my `$PATH`".
2. **The execute permission.** `chmod +x where.sh` lets it be run.
3. **A path to run it by.** `./where.sh` (here) or `scripts/where.sh`. A bare `where.sh`
   only works if its folder is on **`$PATH`**, the list of folders the shell searches for
   commands (`echo "$PATH"` shows it).

> zsh note: for a zsh script use `#!/bin/zsh` (or `#!/usr/bin/env zsh`). Run a file with
> `bash file` or `zsh file` and the shebang is ignored: you chose the program yourself.

Answer the questions to carry on.

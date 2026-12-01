# Where Am I?

The shell always has a **current folder** (also called the *working directory*). Commands
like `ls` work there unless you tell them otherwise.

- **`pwd`** (*print working directory*) prints the full path of the current folder.
- **`cd FOLDER`** (*change directory*) moves into a folder.

```bash
pwd
cd 2019
pwd
```

The second `pwd` prints the same path with `/2019` on the end. Each `/` separates one folder
from the next one inside it.

## Your turn

Mags's 2019 trips are in the `2019` folder. Write a script that goes into `2019`, prints
where it is now, and lists what's there.

> In Exit Zero your script runs in a sandbox, so `pwd` shows a long, made-up path. On your
> own Mac it would be something like `/Users/you/glovebox`.

> zsh note: `cd` and `pwd` are built into both shells and work the same way.

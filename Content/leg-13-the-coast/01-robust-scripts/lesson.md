# Robust Scripts

The Coast is the last leg. The scripts here are ones you'd trust with your own files:

- **Usage:** called wrongly, a script says how to call it (`Usage: name [-n] FOLDER`) on
  **stderr** and exits **2**. With `-h`, it prints the same to stdout and exits 0.
- **Exit codes:** 0 for success, non-zero for failure, so `&&`, `if` and other scripts
  can tell.
- **Errors to stderr**, starting with the script's name: `rename: no such folder: x`.
- **Fail early:** `set -euo pipefail`, and check inputs before doing anything.
- **Options** with `getopts`, including `-n` for a **dry run** and `-v` for **logging**.
- **ShellCheck-clean**, and **tested**.

Two Long Hauls end the road. A Long Haul is a bigger script checked in steps, shown in
the step bar: each step's checks must pass before the next one counts.

Answer the questions to carry on.

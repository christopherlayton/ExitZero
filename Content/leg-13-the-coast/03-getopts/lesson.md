# getopts

`getopts` reads short options one at a time, the standard way:

```bash
dry_run=0 out=""
while getopts ":no:" opt; do
  case $opt in
    n) dry_run=1 ;;
    o) out=$OPTARG ;;            # o: takes a value
    *) echo "Usage: …" >&2; exit 2 ;;
  esac
done
shift $(( OPTIND - 1 ))           # now "$@" is what's left
```

It understands `-n -o file`, `-no file` and `-nofile` alike, and stops at `--` or the first
argument that isn't an option.

## Your turn

Accept `-n` (dry run), `-v` (verbose) and `-o FILE`, then print the settings and the
other arguments:

```text
$ script -n -o report.txt a b
dry_run=1 verbose=0 out=report.txt
args: a b
```

An unknown option prints `Usage: script [-n] [-v] [-o FILE] ARGS…` to stderr and exits 2.

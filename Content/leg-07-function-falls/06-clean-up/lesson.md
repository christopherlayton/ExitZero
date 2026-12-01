# Clean Up After Yourself

Scripts often need a scratch file. **`mktemp`** makes one with a name nothing else is
using (`mktemp -d` makes a folder), and **`trap '…' EXIT`** runs a command when the script
ends, however it ends, so the scratch space never gets left behind:

```bash
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
```

## Your turn

Using a scratch folder from `mktemp -d` (and a trap to remove it), save every town from
every receipt (no headers) to a file in the scratch folder, then print how many different
towns there are, as a plain number.

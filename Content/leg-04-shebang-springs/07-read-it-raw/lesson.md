# Read It Raw

**`read NAME`** reads one line from stdin into a variable. Always write **`read -r`**:
without `-r`, `read` treats backslashes as escape characters and drops them.

```bash
read -r answer
echo "You said: $answer"
```

## Your turn

Your script's stdin holds one line (a fuel receipt note with a backslash in it). Read it
and print `Got: ` followed by the line exactly as it is.

# Is It There?

```bash
if [ -f "$file" ]; then
  echo "found $file"
else
  echo "no $file"
fi
```

`then`, `else` and `fi` (if backwards) each start a new line, or follow a `;`.

## Your turn

Your script gets a file name as `$1`. Print `found NAME` if it's a file, `no NAME` if not.
